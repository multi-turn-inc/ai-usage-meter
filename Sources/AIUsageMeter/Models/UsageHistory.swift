import Foundation
import AIUsageMeterCore

struct UsageHistoryEntry: Codable, Identifiable {
    let id: UUID
    let serviceType: ServiceType
    let timestamp: Date
    let fiveHourUsage: Double?
    let sevenDayUsage: Double?
    /// Which login the sample came from. One provider can have several, and
    /// their numbers are unrelated; nil in entries written before accounts.
    let accountId: String?

    init(serviceType: ServiceType, fiveHourUsage: Double?, sevenDayUsage: Double?,
         accountId: String? = nil, timestamp: Date = Date()) {
        self.id = UUID()
        self.serviceType = serviceType
        self.timestamp = timestamp
        self.fiveHourUsage = fiveHourUsage
        self.sevenDayUsage = sevenDayUsage
        self.accountId = accountId
    }
}

class UsageHistoryStore {
    static let shared = UsageHistoryStore()

    // Keep at most one sample per login and minute, independent of refresh rate.
    private static let retentionInterval: TimeInterval = 7 * 24 * 60 * 60
    private let fileURL: URL

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appFolder = appSupport.appendingPathComponent("AIUsageMeter", isDirectory: true)

        // Create directory if needed
        try? FileManager.default.createDirectory(at: appFolder, withIntermediateDirectories: true)

        fileURL = appFolder.appendingPathComponent("usage_history.json")
    }

    func loadHistory() -> [UsageHistoryEntry] {
        guard let data = try? Data(contentsOf: fileURL),
              let entries = try? JSONDecoder().decode([UsageHistoryEntry].self, from: data) else {
            return []
        }
        return entries
    }

    func saveEntry(_ entry: UsageHistoryEntry) {
        var entries = loadHistory()
        entries.append(entry)
        entries = Self.trim(entries, now: Date())

        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: fileURL)
        }
    }

    static func trim(_ entries: [UsageHistoryEntry], now: Date) -> [UsageHistoryEntry] {
        let cutoff = now.addingTimeInterval(-retentionInterval)
        var latestByMinute: [String: UsageHistoryEntry] = [:]
        for entry in entries where entry.timestamp > cutoff && entry.timestamp <= now {
            let minute = Int(entry.timestamp.timeIntervalSince1970 / 60)
            // Per login, not per provider: several logins refresh within the
            // same minute, and keying by provider kept one and dropped the rest.
            let key = "\(entry.serviceType.rawValue):\(entry.accountId ?? "-"):\(minute)"
            if latestByMinute[key].map({ $0.timestamp < entry.timestamp }) ?? true {
                latestByMinute[key] = entry
            }
        }
        return latestByMinute.values.sorted { $0.timestamp < $1.timestamp }
    }

    func getHistory(for serviceType: ServiceType, hours: Int = 24) -> [UsageHistoryEntry] {
        let cutoff = Date().addingTimeInterval(-Double(hours) * 60 * 60)
        return loadHistory()
            .filter { $0.serviceType == serviceType && $0.timestamp > cutoff }
            .sorted { $0.timestamp < $1.timestamp }
    }

    /// A missing window isn't an observation of 0% usage. In particular,
    /// weekly-only accounts must not dilute the five-hour average.
    struct Bucket {
        private var shortSum = 0.0, longSum = 0.0
        private var shortCount = 0, longCount = 0

        mutating func add(_ sample: UsageHistoryEntry) {
            if let value = sample.fiveHourUsage { shortSum += value; shortCount += 1 }
            if let value = sample.sevenDayUsage { longSum += value; longCount += 1 }
        }

        var fiveHour: Double? { shortCount > 0 ? shortSum / Double(shortCount) : nil }
        var sevenDay: Double? { longCount > 0 ? longSum / Double(longCount) : nil }
    }

    func getHourlyAverages(for serviceType: ServiceType, hours: Int = 24) -> [(hour: Int, fiveHour: Double?, sevenDay: Double?)] {
        let calendar = Calendar.current
        var buckets: [Int: Bucket] = [:]
        for entry in getHistory(for: serviceType, hours: hours) {
            let hour = calendar.component(.hour, from: entry.timestamp)
            buckets[hour, default: Bucket()].add(entry)
        }
        return (0..<24).map { hour in (hour, buckets[hour]?.fiveHour, buckets[hour]?.sevenDay) }
    }

    func getDailyHistory(for serviceType: ServiceType, days: Int = 7) -> [(date: Date, fiveHour: Double?, sevenDay: Double?)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var buckets: [Date: Bucket] = [:]
        for entry in loadHistory() where entry.serviceType == serviceType {
            let day = calendar.startOfDay(for: entry.timestamp)
            buckets[day, default: Bucket()].add(entry)
        }
        return (0..<max(0, days)).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return (day, buckets[day]?.fiveHour, buckets[day]?.sevenDay)
        }
    }
}
