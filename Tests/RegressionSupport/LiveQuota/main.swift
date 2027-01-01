import Foundation
import AIUsageMeterCore

// Standalone fixture runner. Compiles the app's real clients and view models,
// not its launch delegate. No credential lookup, timers, CLI, or network.
@main struct LiveQuotaRegression {
    @MainActor static func main() throws {
        precondition(AppState.isFixtureRun && AppState.isRenderRun)
        let now = Date()
        let state = AppState()
        precondition(state.services.isEmpty)
        var count = 0
        func check(_ condition: Bool, _ name: String) {
            precondition(condition, name)
            count += 1
        }
        func claude(_ json: String) throws -> UsageData {
            try AnthropicClient.decodeUsage(Data(json.utf8), tier: "max", now: now)
        }
        let mixed = try claude(#"{"five_hour":{"utilization":1},"seven_day":{"utilization":40},"limits":[{"kind":"session","percent":28,"resets_at":"2030-02-01T13:00:00.000Z"},{"kind":"weekly_model","percent":100,"scope":{"model":{"id":"test"}}}]}"#)
        check(mixed.fiveHourUsage == 28 && mixed.resetDate != nil, "list wins over old session value")
        check(mixed.sevenDayUsage == 40 && mixed.windows.count == 3, "legacy weekly fills missing window")
        check(mixed.windows[1].role == .model, "scoped model retained")
        let limitsOnly = try claude(#"{"limits":[{"kind":"weekly_all","percent":62},{"kind":"session","percent":7}]}"#)
        check(limitsOnly.fiveHourUsage == 7 && limitsOnly.sevenDayUsage == 62, "no legacy fields")
        let partial = try claude(#"{"seven_day":{"utilization":13}}"#)
        check(partial.fiveHourUsage == nil && partial.resetDate == nil && partial.usagePercentage == 13, "no fake 5h reset")
        // A separate weekly cap (even a high one) is not a 5h session.
        let weeklyOnly = try claude(#"{"five_hour":null,"seven_day":{"utilization":61},"limits":[{"kind":"weekly_all","group":"weekly","percent":61,"is_active":true},{"kind":"weekly_scoped","group":"weekly","percent":97,"is_active":false,"scope":{"model":{"display_name":"Example"}}}]}"#)
        check(weeklyOnly.fiveHourUsage == nil && weeklyOnly.sevenDayUsage == 61, "weekly model cap cannot supply the missing short axis")
        check(weeklyOnly.windows.fiveHour == nil && weeklyOnly.resetDate == nil, "no session reset invented")
        let model = try claude(#"{"limits":[{"kind":"weekly_all","percent":95,"scope":{"model":{"id":"x"}}}]}"#)
        check(model.sevenDayUsage == nil, "scoped limit cannot become account quota")
        check((try? claude(#"{"limits":[]}"#)) == nil, "unknown is not 0 percent")
        func displayed(_ data: UsageData) -> [UsageWindow] {
            ClaudeQuotaStrip(windows: data.windows, now: now).slots
        }
        let pending = displayed(weeklyOnly)
        check(pending.count == 2 && pending.fiveHour == nil, "no 5h cell or spacer when absent")
        check(pending[0] == weeklyOnly.windows.sevenDay && pending[1].role == .model, "7d and model fill the two columns")
        check(weeklyOnly.windows.count == 2 && weeklyOnly.fiveHourUsage == nil, "presentation never invents a sample")
        check(displayed(limitsOnly).map(\.label) == ["5h", "7d"], "stable order for reversed windows")
        check(displayed(mixed).map(\.role) == [.session, .weekly, .model], "session has priority over model")
        check(displayed(partial).map(\.label) == ["7d"], "weekly-only has a single full-width bar")
        let idle = try claude(#"{"five_hour":{"utilization":0},"seven_day":{"utilization":41}}"#)
        let full = try claude(#"{"five_hour":{"utilization":100},"seven_day":{"utilization":41}}"#)
        check(displayed(idle).first?.percent == 0 && displayed(full).first?.percent == 100, "both real endpoints stay visible")
        check(displayed(model).map(\.role) == [.model], "model-only never passes for 5h")
        check(displayed(mixed).first?.resetsAt == mixed.resetDate && mixed.resetDate != nil, "real reset time retained")
        check(displayed(limitsOnly).first?.percent == 7 && displayed(weeklyOnly).first?.role == .weekly, "5h disappears without stale fallback")
        let shortOnly = try claude(#"{"five_hour":{"utilization":0}}"#)
        check(displayed(shortOnly).map(\.label) == ["5h"], "standalone 5h retained even at zero")
        check([mixed, weeklyOnly, idle].map { displayed($0).map(\.role) } == [[.session, .weekly, .model], [.weekly, .model], [.session, .weekly]], "5h reappears only when reported")
        let snapshot = CodexUsageSnapshot.parse(Data(#"{"rate_limit":{"primary_window":{"limit_window_seconds":604800,"used_percent":3,"reset_after_seconds":5000},"secondary_window":null}}"#.utf8), now: now)!
        let windows = CodexClient.windows(from: snapshot)
        check(windows.count == 1 && windows.first?.label == "7d", "weekly-only plan")
        check(windows.fiveHour == nil && windows.sevenDay?.percent == 3, "3% belongs to 7d")
        check(windows.sevenDay?.resetsAt == now.addingTimeInterval(5000), "weekly reset kept")
        let unknown = CodexUsageSnapshot.parse(Data(#"{"rate_limit":{"primary_window":{"used_percent":4}}}"#.utf8))!
        let unidentified = CodexClient.windows(from: unknown)
        check(unidentified.fiveHour == nil && unidentified.sevenDay == nil, "no assumed duration")
        let pair = CodexUsageSnapshot.parse(Data(#"{"rate_limit":{"primary_window":{"used_percent":6,"limit_window_seconds":18000},"secondary_window":{"used_percent":4,"limit_window_seconds":604800}},"spend_control":{"individual_limit":{"used_percent":90,"limit_window_seconds":604800}}}"#.utf8))!
        let both = CodexClient.windows(from: pair)
        check(both.fiveHour?.percent == 6 && both.sevenDay?.percent == 4 && both.count == 3, "spend is not a second weekly")
        func retry(_ raw: String?) -> Date {
            let r = HTTPURLResponse(url: URL(string:"https://example.invalid")!, statusCode:429, httpVersion:nil, headerFields:raw.map{["retry-after":$0]})!
            return AnthropicClient.retryDate(from: r, now: now)
        }
        check(retry("1800") == now.addingTimeInterval(1800), "respect long retry-after")
        check(retry("5") >= now.addingTimeInterval(60), "do not burst on a short wait")
        check(retry(nil) >= now.addingTimeInterval(300), "do not retry instantly on missing header")
        let deadline = Date(timeIntervalSince1970: 2_208_988_800)
        if deadline > now.addingTimeInterval(60) {
            check(retry("Sun, 01 Jan 2040 00:00:00 GMT") == deadline, "HTTP-date Retry-After")
        }
        // Isolated defaults supplied by the runner. BlogRenderer names are fixtures.
        BlogRenderer.installFixture(into: state)
        let c = state.services[0], x = state.services[4]
        check(x.fiveHourUsage == nil && x.sevenDayUsage == 18, "weekly-only demo matches the real meter")
        check(x.usage.resetDate == nil && x.usage.sevenDayResetDate != nil, "demo reset follows its window")
        let managed = state.services[3].account
        state.services = [c, x]
        c.receive(.success(mixed)); c.snapshotBeforeRefresh()
        check(c.hasLiveQuota && c.historySample?.fiveHourUsage == 28, "fresh history")
        c.receive(.failure(APIError.rateLimitExceeded(resetDate: now.addingTimeInterval(1800))), now:now)
        check(c.hasLoaded && !c.isAuthError && !c.hasLiveQuota && !c.showsMeter, "429 never appears live")
        check(c.historySample == nil && c.usage == mixed, "cached sample neither lost nor rewritten")
        state.updateAdvice()
        check(state.recommendations[.claude]?.useNow == nil, "no recommendation during lockout")
        c.receive(.failure(APIError.unauthorized))
        check(c.isAuthError && !c.showsMeter, "401 is actionable login failure")
        c.receive(.failure(APIError.invalidResponse))
        check(!c.isAuthError && c.failure == .unavailable, "bad data does not prompt login")
        c.receive(.success(limitsOnly))
        check(c.failure == nil && c.historySample?.sevenDayUsage == 62 && c.showsMeter, "fresh response recovers")
        var cached = partial
        cached.localObservationAt = now.addingTimeInterval(-400)
        c.receive(.success(cached))
        check(c.historySample == nil && !c.hasLiveQuota && !c.showsMeter, "CLI fallback is not a fresh reading")
        c.receive(.success(.placeholder(for:.claude)))
        check(c.failure == .unavailable && !c.hasLiveQuota, "empty observation fails closed")
        let first = ServiceViewModel(config: ServiceConfig(serviceType:.claude),usage:.placeholder(for:.claude))
        first.receive(.failure(APIError.rateLimitExceeded(resetDate:nil)), now:now)
        check(!first.hasLoaded && !first.showsMeter && first.historySample == nil, "cold start unavailable")
        let quota = UsageData(tokensUsed:0,tokensLimit:0,inputTokens:nil,outputTokens:nil,periodStart:now,periodEnd:now,resetDate:windows.fiveHour?.resetsAt,sevenDayResetDate:windows.sevenDay?.resetsAt,currentCost:nil,projectedCost:nil,currency:"USD",tier:"Codex",lastUpdated:now,fiveHourUsage:windows.fiveHour?.percent,sevenDayUsage:windows.sevenDay?.percent,windows:windows)
        x.receive(.success(quota))
        check(x.historySample?.sevenDayUsage == 3 && x.historySample?.fiveHourUsage == nil, "Codex weekly history")
        var waiting = quota
        waiting.awaitsLocalStats = true
        x.receive(.success(waiting))
        check(x.acceptsLocalStats && x.historySample?.sevenDayUsage == 3, "quota ready before token scan")
        let stats = CodexClient.SessionStats(totalTokens: 42, inputTokens: 40, outputTokens: 2, estimatedCost: 1)
        x.applyLocalStats(stats, observed:now.addingTimeInterval(-1))
        check(x.acceptsLocalStats && x.usage.tokensUsed == 0, "obsolete scan cannot overwrite newer data")
        x.applyLocalStats(stats, observed:now)
        check(!x.acceptsLocalStats && x.usage.tokensUsed == 42 && x.usage.currentCost == 1 && x.historySample?.timestamp == now && x.sevenDayUsage == 3, "token total does not move quota or clock")
        let secondary = ServiceViewModel(config: ServiceConfig(serviceType:.codex), usage:quota, account:managed)
        secondary.receive(.success(waiting))
        check(!secondary.acceptsLocalStats, "managed workspace must not inherit CLI totals")
        secondary.applyLocalStats(stats, observed: now)
        check(secondary.usage.tokensUsed == 0, "managed workspace remains untouched")
        let failed = ServiceViewModel(config:ServiceConfig(serviceType:.codex),usage:quota,account:x.account)
        failed.receive(.success(waiting)); failed.receive(.failure(APIError.unauthorized))
        failed.applyLocalStats(stats, observed:now)
        check(failed.usage.tokensUsed == 0 && failed.historySample == nil, "scan cannot turn a failed request into a success")
        var bucket = UsageHistoryStore.Bucket()
        bucket.add(x.historySample!)
        check(bucket.fiveHour == nil && bucket.sevenDay == 3, "weekly-only history stays weekly")
        bucket.add(UsageHistoryEntry(serviceType:.codex, fiveHourUsage:40, sevenDayUsage:nil))
        check(bucket.fiveHour == 40 && bucket.sevenDay == 3, "independent averages ignore absent samples")
        bucket.add(UsageHistoryEntry(serviceType:.codex, fiveHourUsage:0, sevenDayUsage:0))
        check(bucket.fiveHour == 20 && bucket.sevenDay == 1.5, "observed zero counts")
        print("PASS: \(count) offline checks; Codex used: 5h=nil, 7d=3; Claude 429 -> 401 -> success verified")
    }
}
