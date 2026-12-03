import Foundation

public enum FilterPreset: String, Codable, CaseIterable, Identifiable, Sendable {
    case light
    case standard
    case strict

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .light: "轻度"
        case .standard: "标准"
        case .strict: "极致"
        }
    }

    public var subtitle: String {
        switch self {
        case .light: "只过滤明显噪音"
        case .standard: "推荐的平衡策略"
        case .strict: "更积极地折叠低质内容"
        }
    }
}

public enum InterceptionMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case collapse
    case strip

    public var id: String { rawValue }
    public var title: String { self == .collapse ? "折叠条" : "无痕隐藏" }
}

public struct CustomKeyword: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var pattern: String
    public var isRegex: Bool
    public var enabled: Bool

    public init(id: String = UUID().uuidString, pattern: String, isRegex: Bool = false, enabled: Bool = true) {
        self.id = id
        self.pattern = pattern
        self.isRegex = isRegex
        self.enabled = enabled
    }
}

public struct DomainRule: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var domain: String
    public var enabled: Bool

    public init(id: String = UUID().uuidString, domain: String, enabled: Bool = true) {
        self.id = id
        self.domain = domain
        self.enabled = enabled
    }
}

public struct AppSettings: Codable, Sendable {
    public static let featureIDs = [
        "replySpam", "engagementBait", "highFrequency", "tagSpam",
        "accountQuality", "hidePromotedAds", "grokFilter", "domainFilter",
        "exemptFollowing", "exemptFollowers"
    ]

    public var revision: Int
    public var enabled: Bool
    public var preset: FilterPreset
    public var interceptionMode: InterceptionMode
    public var disabledBuiltinRuleIDs: [String]
    public var enabledCloudLangGroups: [String]
    public var customKeywords: [CustomKeyword]
    public var domains: [DomainRule]
    public var whitelistHandles: [String]
    public var blocklistHandles: [String]
    public var featureFlags: [String: Bool]
    public var languageFilterEnabled: Bool
    public var languageFilterMode: String
    public var languageFilterLanguages: [String]
    public var onboardingCompleted: Bool

    public static let initial = AppSettings(
        revision: 1,
        enabled: true,
        preset: .standard,
        interceptionMode: .collapse,
        disabledBuiltinRuleIDs: [],
        enabledCloudLangGroups: ["universal", "en", "zh"],
        customKeywords: [],
        domains: [],
        whitelistHandles: [],
        blocklistHandles: [],
        featureFlags: [:],
        languageFilterEnabled: false,
        languageFilterMode: "allow",
        languageFilterLanguages: ["zh", "en", "ja"],
        onboardingCompleted: false
    )

    public func isFeatureEnabled(_ id: String) -> Bool {
        featureFlags[id] ?? true
    }
}

public struct FilterEvent: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var tweetId: String
    public var authorScreenName: String
    public var authorName: String
    public var tweetSnippet: String
    public var reasonText: String
    public var ruleId: String
    public var scene: String
    public var timestamp: TimeInterval

    public var date: Date { Date(timeIntervalSince1970: timestamp / 1000) }
}

public struct ActivityStats: Codable, Sendable {
    public var totalBlocked: Int
    public var byDay: [String: Int]
    public var byRule: [String: Int]

    public static let empty = ActivityStats(totalBlocked: 0, byDay: [:], byRule: [:])

    public var todayCount: Int {
        byDay[SharedRepository.dateKey(for: Date())] ?? 0
    }
}

public struct BuiltinRule: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var pattern: String
    public var isRegex: Bool
    public var scopes: [String]
    public var onlyInReplies: Bool?
    public var langGroup: String?
    public var packCategory: String?
    public var note: String?
    public var enabled: Bool

    public var categoryTitle: String {
        switch packCategory ?? "" {
        case "cliche": "烂梗与营销"
        case "crypto": "币圈喊单"
        case "follow": "互关增粉"
        case "nsfw": "色情私域"
        case "scam": "黑产与诈骗"
        default: "通用"
        }
    }

    public var languageTitle: String {
        switch langGroup ?? "universal" {
        case "zh": "中文"
        case "en": "English"
        case "ja": "日本語"
        case "ko": "한국어"
        case "es": "Español"
        case "pt": "Português"
        case "fr": "Français"
        case "de": "Deutsch"
        case "ru": "Русский"
        default: "通用"
        }
    }
}
