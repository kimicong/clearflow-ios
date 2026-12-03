import Foundation

public final class SharedRepository: @unchecked Sendable {
    public static let suiteName = "group.com.keepxclean.ios.shared"
    public static let extensionBundleIdentifier = "com.keepxclean.ios.Extension"
    public static let shared = SharedRepository()

    private enum Key {
        static let settings = "settings.v1"
        static let logs = "logs.v1"
        static let stats = "stats.v1"
    }

    private let defaults: UserDefaults?
    private let queue = DispatchQueue(label: "com.keepxclean.ios.repository")
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults? = UserDefaults(suiteName: SharedRepository.suiteName)) {
        self.defaults = defaults
    }

    public func loadSettings() -> AppSettings {
        queue.sync {
            guard let data = defaults?.data(forKey: Key.settings),
                  let value = try? decoder.decode(AppSettings.self, from: data) else {
                return .initial
            }
            return value
        }
    }

    @discardableResult
    public func updateSettings(_ mutation: (inout AppSettings) -> Void) -> AppSettings {
        queue.sync {
            var value: AppSettings
            if let data = defaults?.data(forKey: Key.settings),
               let decoded = try? decoder.decode(AppSettings.self, from: data) {
                value = decoded
            } else {
                value = .initial
            }
            mutation(&value)
            value.revision = max(Int(Date().timeIntervalSince1970 * 1000), value.revision + 1)
            if let data = try? encoder.encode(value) {
                defaults?.set(data, forKey: Key.settings)
            }
            return value
        }
    }

    public func loadLogs() -> [FilterEvent] {
        queue.sync {
            guard let data = defaults?.data(forKey: Key.logs),
                  let logs = try? decoder.decode([FilterEvent].self, from: data) else {
                return []
            }
            return logs
        }
    }

    public func loadStats() -> ActivityStats {
        queue.sync {
            guard let data = defaults?.data(forKey: Key.stats),
                  let stats = try? decoder.decode(ActivityStats.self, from: data) else {
                return .empty
            }
            return stats
        }
    }

    public func appendLogs(_ incoming: [FilterEvent]) {
        guard !incoming.isEmpty else { return }
        queue.sync {
            let existing = (try? decoder.decode([FilterEvent].self, from: defaults?.data(forKey: Key.logs) ?? Data())) ?? []
            var seen = Set(existing.map(\.id))
            let fresh = incoming.filter { seen.insert($0.id).inserted }
            guard !fresh.isEmpty else { return }
            let logs = Array((fresh + existing).prefix(200))
            if let data = try? encoder.encode(logs) {
                defaults?.set(data, forKey: Key.logs)
            }

            var stats = (try? decoder.decode(ActivityStats.self, from: defaults?.data(forKey: Key.stats) ?? Data())) ?? .empty
            for event in fresh {
                stats.totalBlocked += 1
                stats.byDay[Self.dateKey(for: event.date), default: 0] += 1
                stats.byRule[event.ruleId, default: 0] += 1
            }
            let validDayKeys = Set((0..<31).map { Self.dateKey(for: Date().addingTimeInterval(TimeInterval(-$0 * 86_400))) })
            stats.byDay = stats.byDay.filter { validDayKeys.contains($0.key) }
            if let data = try? encoder.encode(stats) {
                defaults?.set(data, forKey: Key.stats)
            }
        }
    }

    public func clearActivity() {
        queue.sync {
            defaults?.removeObject(forKey: Key.logs)
            defaults?.removeObject(forKey: Key.stats)
        }
    }

    public static func dateKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
