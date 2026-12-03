import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    @Published private(set) var settings: AppSettings
    @Published private(set) var logs: [FilterEvent] = []
    @Published private(set) var stats: ActivityStats = .empty

    private let repository = SharedRepository.shared

    init() {
        settings = repository.loadSettings()
        refreshActivity()
    }

    func refresh() {
        settings = repository.loadSettings()
        refreshActivity()
    }

    func refreshActivity() {
        logs = repository.loadLogs()
        stats = repository.loadStats()
    }

    func mutate(_ mutation: (inout AppSettings) -> Void) {
        settings = repository.updateSettings(mutation)
    }

    func addKeyword(pattern: String, isRegex: Bool) -> String? {
        let trimmed = pattern.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 200 else { return "请输入 1–200 个字符的规则" }
        if isRegex {
            do {
                _ = try NSRegularExpression(pattern: trimmed, options: [.caseInsensitive])
            } catch {
                return "正则表达式无效，请检查语法"
            }
        }
        guard !settings.customKeywords.contains(where: { $0.pattern == trimmed }) else {
            return "这条关键词已经存在"
        }
        mutate { $0.customKeywords.append(CustomKeyword(pattern: trimmed, isRegex: isRegex)) }
        return nil
    }

    func addDomain(_ input: String) -> String? {
        let domain = Self.normalizedDomain(input)
        guard !domain.isEmpty, domain.contains("."), domain.count <= 253 else {
            return "请输入有效域名，例如 spam-example.com"
        }
        guard !settings.domains.contains(where: { $0.domain == domain }) else {
            return "这个域名已经存在"
        }
        mutate { $0.domains.append(DomainRule(domain: domain)) }
        return nil
    }

    func addHandle(_ input: String, to keyPath: WritableKeyPath<AppSettings, [String]>) -> String? {
        let handle = input.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "@"))
        guard handle.range(of: #"^[A-Za-z0-9_]{1,15}$"#, options: .regularExpression) != nil else {
            return "请输入有效的 X 用户名，不需要输入完整链接"
        }
        let normalized = handle.lowercased()
        let other: WritableKeyPath<AppSettings, [String]> = keyPath == \.whitelistHandles ? \.blocklistHandles : \.whitelistHandles
        mutate { settings in
            settings[keyPath: keyPath].removeAll { $0.lowercased() == normalized }
            settings[keyPath: other].removeAll { $0.lowercased() == normalized }
            settings[keyPath: keyPath].append(handle)
        }
        return nil
    }

    func clearActivity() {
        repository.clearActivity()
        refreshActivity()
    }

    static func normalizedDomain(_ input: String) -> String {
        var value = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        value = value.replacingOccurrences(of: #"^https?://"#, with: "", options: .regularExpression)
        value = value.replacingOccurrences(of: #"^www\."#, with: "", options: .regularExpression)
        if let end = value.firstIndex(where: { "/?#".contains($0) }) {
            value = String(value[..<end])
        }
        return value.trimmingCharacters(in: CharacterSet(charactersIn: "."))
    }
}
