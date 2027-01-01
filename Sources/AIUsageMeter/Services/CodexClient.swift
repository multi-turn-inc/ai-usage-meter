import Foundation
import AIUsageMeterCore

class CodexClient: BaseAPIClient, AIServiceAPI {
    private let codexHome: String
    /// When set, this client reports one specific workspace rather than the
    /// machine's default Codex login.
    private let account: ProviderAccount?

    override init(config: ServiceConfig) {
        // CODEX_HOME defaults to ~/.codex
        self.codexHome = ProcessInfo.processInfo.environment["CODEX_HOME"]
            ?? NSHomeDirectory() + "/.codex"
        self.account = nil
        super.init(config: config)
    }

    init(config: ServiceConfig, account: ProviderAccount?) {
        self.account = account
        // A managed account keeps its whole CODEX_HOME beside its auth.json.
        if case .file(let path) = account?.source {
            self.codexHome = (path as NSString).deletingLastPathComponent
        } else {
            self.codexHome = ProcessInfo.processInfo.environment["CODEX_HOME"]
                ?? NSHomeDirectory() + "/.codex"
        }
        super.init(config: config)
    }

    // MARK: - AIServiceAPI

    func fetchUsage() async throws -> UsageData {
        // Local rollouts are written by whichever login ~/.codex holds. They say
        // nothing about any other workspace — reading them for one showed the
        // default workspace's numbers under another workspace's name.
        let readsLocalLogs = (account == nil || account?.isDefault == true)
            && codexHome == CodexSessionParser.shared.codexHome

        let fetchStartedAt = Date()
        var authRoot = loadAuthJSON()
        var snapshot: CodexUsageSnapshot?
        do {
            snapshot = try await fetchRemoteUsage(authRoot: authRoot)
        } catch APIError.unauthorized {
            // A login this app created has no other owner, so renewing it is
            // safe — and nothing else ever will.
            if let account, account.isSelfManaged, case .file(let path) = account.source,
               let renewed = try? await CodexTokenRefresher.renew(authFile: URL(fileURLWithPath: path)) {
                authRoot = renewed
                snapshot = try await fetchRemoteUsage(authRoot: renewed)
            }
            if snapshot == nil {
                throw APIError.httpError(
                    statusCode: 401,
                    message: account?.isSelfManaged == true
                        ? "\(account?.label ?? "Codex"): 로그인이 만료되었습니다 — 다시 로그인해 주세요"
                        : "\(account?.label ?? "Codex"): 토큰이 만료됨 — 해당 계정을 한 번 사용하면 자동 복구됩니다"
                )
            }
        } catch APIError.rateLimitExceeded(let date) {
            throw APIError.rateLimitExceeded(resetDate: date)
        } catch APIError.httpError(403, _) {
            throw APIError.httpError(statusCode: 403, message: nil)
        } catch {
            // The CLI's own login can fall back on what its rollouts recorded;
            // any other login has nothing else to go on.
            if !readsLocalLogs { throw error }
        }

        let identity = authRoot.flatMap(CodexTokenIdentity.from(authJSON:))
        let periodStart = Date().addingTimeInterval(-86_400)
        // The quota response is ready. Never hold it behind a cold scan of GBs
        // of local rollouts: only an offline fallback needs them synchronously.
        // AppState fills the default login's token totals after its background scan.
        let sessions = snapshot == nil && readsLocalLogs
            ? CodexSessionParser.shared.parse(since: periodStart) : nil
        let now = Date()
        let windows: [UsageWindow]
        let planType: String?
        let localObservationAt: Date?
        if let snapshot {
            // A remote response is authoritative, including absent windows and reset dates.
            windows = Self.windows(from: snapshot)
            planType = snapshot.planType
            localObservationAt = nil
        } else {
            // Rollouts can survive a login change. Without a current login boundary,
            // or if the last observation predates it, we cannot attribute the data.
            guard let limits = sessions?.rateLimits, let observedAt = limits.observedAt,
                  let auth = authRoot.flatMap(codexAuthInfo(from:)),
                  let loginAt = (try? FileManager.default.attributesOfItem(atPath: "\(codexHome)/auth.json")[.modificationDate]) as? Date,
                  loginAt <= fetchStartedAt, observedAt >= loginAt else { throw APIError.invalidResponse }
            if let userID = account?.personKey, userID != identity?.userId {
                throw APIError.invalidResponse
            }
            if let workspaceID = account?.chatGPTAccountId,
               workspaceID != (auth.chatGPTAccountId ?? identity?.workspaceId) {
                throw APIError.invalidResponse
            }
            windows = limits.activeWindows(at: now).map {
                Self.rateWindow(percent: $0.percent, seconds: $0.seconds, resetsAt: $0.resetsAt)
            }
            planType = limits.planType
            localObservationAt = observedAt
        }
        guard !windows.isEmpty || snapshot?.limitReached == true else { throw APIError.invalidResponse }

        let sessionStats = sessions.map { Self.tokenStats(from: $0.events) }
        var workspaces: [ChatGPTWorkspace] = []
        if snapshot != nil, let userId = identity?.userId, let token = accessToken(in: authRoot) {
            workspaces = await ChatGPTDirectoryCache.shared.workspaces(userId: userId, accessToken: token)
        }
        let workspace = workspaces.first { $0.id == identity?.workspaceId }

        var usage = UsageData(
            tokensUsed: sessionStats?.totalTokens ?? 0,
            tokensLimit: 0, // No token quota is reported; message counts are not a limit.
            inputTokens: sessionStats?.inputTokens,
            outputTokens: sessionStats?.outputTokens,
            periodStart: periodStart,
            periodEnd: now,
            resetDate: windows.fiveHour?.resetsAt,
            sevenDayResetDate: windows.sevenDay?.resetsAt,
            currentCost: sessionStats?.estimatedCost,
            projectedCost: nil,
            currency: "USD",
            tier: planType.map { "Codex \($0.capitalized)" } ?? "Codex",
            lastUpdated: localObservationAt ?? now,
            fiveHourUsage: windows.fiveHour?.percent,
            sevenDayUsage: windows.sevenDay?.percent,
            windows: windows
        )
        usage.awaitsLocalStats = readsLocalLogs && snapshot != nil
        usage.localObservationAt = localObservationAt
        usage.limitReached = snapshot?.limitReached ?? false
        usage.workspaces = workspaces
        usage.plan = PlanIdentity(
            key: identity?.planKey,
            personKey: identity?.userId ?? account?.personKey,
            email: identity?.email ?? account?.email,
            orgName: workspace?.displayName ?? account?.organizationName,
            planName: PlanNames.chatGPT(planType: planType ?? identity?.planType)
                ?? workspace?.planName ?? account?.planName
        )
        return usage
    }

    /// Slot order is not a duration: a primary can itself be the only weekly limit.
    private static func rateWindow(percent: Double, seconds: TimeInterval?, resetsAt: Date?) -> UsageWindow {
        UsageWindow(
            label: seconds.flatMap { Int(exactly: $0) }.map(UsageWindow.label(forSeconds:)) ?? "?",
            percent: percent,
            resetsAt: resetsAt,
            isCritical: percent >= 100,
            role: (seconds ?? 0) >= 86_400 ? .weekly : .session,
            windowSeconds: seconds
        )
    }

    static func windows(from snapshot: CodexUsageSnapshot) -> [UsageWindow] {
        var windows = [snapshot.primary, snapshot.secondary].compactMap { $0 }.map {
            rateWindow(percent: $0.usedPercent, seconds: $0.windowSeconds, resetsAt: $0.resetsAt)
        }
        if let spend = snapshot.spend {
            windows.append(UsageWindow(
                label: "credits",
                percent: spend.usedPercent,
                resetsAt: spend.resetsAt,
                isCritical: spend.usedPercent >= 100,
                role: .spend,
                windowSeconds: spend.windowSeconds
            ))
        }
        return windows
    }

    // MARK: - Local Session Analysis

    struct SessionStats: Sendable {
        var totalTokens: Int64 = 0
        var inputTokens: Int64 = 0
        var outputTokens: Int64 = 0
        var estimatedCost: Decimal = 0
    }

    static func tokenStats(from events: [CodexUsageEvent]) -> SessionStats {
        var stats = SessionStats()
        var costUSD: Double = 0
        for event in events {
            stats.totalTokens += event.totalTokens
            stats.inputTokens += event.inputTokens
            stats.outputTokens += event.outputTokens
            costUSD += ModelPricing.shared.codexCost(
                model: event.model,
                input: event.inputTokens,
                cachedInput: event.cachedInputTokens,
                output: event.outputTokens
            )
        }

        stats.estimatedCost = Decimal(costUSD)

        return stats
    }

    private struct CodexAuthInfo {
        let accessToken: String
        let baseURL: URL?
        /// ChatGPT workspace this token belongs to, sent as `ChatGPT-Account-Id`.
        let chatGPTAccountId: String?
    }

    /// Reads this login's usage from the backend.
    ///
    /// The token decides which workspace answers: the backend ignores a
    /// `ChatGPT-Account-Id` naming any other workspace and reports the token's
    /// own. The header is still sent because the CLI sends it.
    private func fetchRemoteUsage(authRoot: [String: Any]?) async throws -> CodexUsageSnapshot? {
        guard let authInfo = authRoot.flatMap(codexAuthInfo(from:)) else {
            return nil
        }

        let baseCandidates = buildBaseURLCandidates(authInfo: authInfo)
        var lastError: Error?

        for baseURL in baseCandidates {
            for endpoint in usageEndpointCandidates(for: baseURL) {
                do {
                    var headers = [
                        "Authorization": "Bearer \(authInfo.accessToken)",
                        "Accept": "application/json",
                        "User-Agent": "AIUsageMeter/1.0"
                    ]
                    if let workspace = authInfo.chatGPTAccountId ?? account?.chatGPTAccountId {
                        headers["ChatGPT-Account-Id"] = workspace
                    }
                    let (data, _) = try await performRequest(url: endpoint, headers: headers)

                    if let snapshot = CodexUsageSnapshot.parse(data) {
                        return snapshot
                    }
                } catch let error as APIError {
                    switch error {
                    case .unauthorized, .rateLimitExceeded, .httpError(403, _): throw error
                    default: lastError = error
                    }
                } catch {
                    lastError = error
                }
            }
        }

        if let error = lastError {
            throw error
        }

        return nil
    }

    private func loadAuthJSON() -> [String: Any]? {
        let authPath = "\(codexHome)/auth.json"
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: authPath)) else {
            return nil
        }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private func accessToken(in json: [String: Any]?) -> String? {
        guard let json else { return nil }
        if let tokens = json["tokens"] as? [String: Any],
           let token = tokens["access_token"] as? String, !token.isEmpty {
            return token
        }
        let token = (json["access_token"] as? String)
            ?? (json["accessToken"] as? String)
            ?? (json["token"] as? String)
            ?? (json["OPENAI_API_KEY"] as? String)
        return token.flatMap { $0.isEmpty ? nil : $0 }
    }

    private func codexAuthInfo(from json: [String: Any]) -> CodexAuthInfo? {
        guard let token = accessToken(in: json) else {
            return nil
        }

        let baseURLString = (json["api_base_url"] as? String)
            ?? (json["base_url"] as? String)
            ?? (json["baseURL"] as? String)

        let baseURL = baseURLString.flatMap { URL(string: $0) }
        let workspace = (json["tokens"] as? [String: Any])?["account_id"] as? String
        return CodexAuthInfo(accessToken: token, baseURL: baseURL, chatGPTAccountId: workspace)
    }

    /// Returns true if `url` is allowed to receive the Bearer token.
    /// Requires https and a host on the OpenAI/ChatGPT allowlist.
    private func isAllowedBaseURL(_ url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host else { return false }
        let allowed = ["api.openai.com", "chatgpt.com", "backend.chatgpt.com"]
        if allowed.contains(host) { return true }
        // *.openai.com subdomains
        if host.hasSuffix(".openai.com") { return true }
        return false
    }

    private func buildBaseURLCandidates(authInfo: CodexAuthInfo) -> [URL] {
        var candidates: [URL] = []
        var seen = Set<String>()

        if let baseURL = authInfo.baseURL {
            if isAllowedBaseURL(baseURL), !seen.contains(baseURL.absoluteString) {
                candidates.append(baseURL)
                seen.insert(baseURL.absoluteString)
            }
            // Non-allowed custom URLs are silently ignored; fall through to defaults.
        }

        if let configURL = loadCodexBaseURLFromConfig() {
            if isAllowedBaseURL(configURL), !seen.contains(configURL.absoluteString) {
                candidates.append(configURL)
                seen.insert(configURL.absoluteString)
            }
        }

        // chatgpt.com is the host that answers; trying api.openai.com first cost
        // two failed requests per account on every refresh.
        let defaults = ["https://chatgpt.com", "https://api.openai.com"]
        for base in defaults {
            if let url = URL(string: base), !seen.contains(url.absoluteString) {
                candidates.append(url)
                seen.insert(url.absoluteString)
            }
        }

        return candidates
    }

    private func loadCodexBaseURLFromConfig() -> URL? {
        let configPath = "\(codexHome)/config.toml"
        guard let content = try? String(contentsOfFile: configPath, encoding: .utf8) else {
            return nil
        }

        let keys = ["api_base_url", "base_url"]
        for key in keys {
            if let value = parseTomlStringValue(content, key: key) {
                return URL(string: value)
            }
        }

        return nil
    }

    private func parseTomlStringValue(_ content: String, key: String) -> String? {
        for rawLine in content.split(separator: "\n") {
            let line = rawLine.split(separator: "#", maxSplits: 1).first ?? ""
            let parts = line.split(separator: "=", maxSplits: 1)
            guard parts.count == 2 else { continue }

            let keyPart = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
            guard keyPart == key else { continue }

            let valuePart = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            guard valuePart.hasPrefix("\"") && valuePart.hasSuffix("\"") else { continue }

            return String(valuePart.dropFirst().dropLast())
        }

        return nil
    }

    private func usageEndpointCandidates(for baseURL: URL) -> [URL] {
        let isChatGPT = baseURL.host?.contains("chatgpt.com") == true || baseURL.path.contains("backend-api")
        let paths = isChatGPT
            ? ["/backend-api/wham/usage", "/api/codex/usage"]
            : ["/api/codex/usage", "/backend-api/wham/usage"]

        return paths.compactMap { buildURL(baseURL: baseURL, path: $0) }
    }

    private func buildURL(baseURL: URL, path: String) -> URL? {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            return nil
        }

        components.path = path
        components.query = nil
        return components.url
    }
}
