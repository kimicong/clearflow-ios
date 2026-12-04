import SwiftUI

struct KeywordSandboxView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: SettingsStore
    @State private var text = "回复「666」即可免费领取，稳赚不赔！"
    @State private var replyContext = true

    private var matches: [BuiltinRule] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let enabledGroups = Set(store.settings.enabledCloudLangGroups)
        let disabled = Set(store.settings.disabledBuiltinRuleIDs)
        return RuleCatalog.shared.filter { rule in
            guard rule.enabled,
                  !disabled.contains(rule.id),
                  enabledGroups.contains(rule.langGroup ?? "universal"),
                  rule.scopes.contains("text"),
                  replyContext || rule.onlyInReplies != true else { return false }
            return Self.matches(pattern: rule.pattern, isRegex: rule.isRegex, text: trimmed)
        }
    }

    private var customMatches: [CustomKeyword] {
        store.settings.customKeywords.filter { item in
            item.enabled && Self.matches(pattern: item.pattern, isRegex: item.isRegex, text: text)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("粘贴一段文本，查看会命中哪些公共或自定义关键词。此预览不包含账号行为规则、白名单和上下文豁免。")
                        .font(.subheadline)
                        .foregroundStyle(.kxcSecondary)
                        .lineSpacing(3)
                    TextEditor(text: $text)
                        .frame(minHeight: 140)
                        .padding(8)
                        .scrollContentBackground(.hidden)
                        .background(.kxcBackground, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.black.opacity(0.08)))
                    Toggle("按评论区语境测试", isOn: $replyContext)
                    resultSection
                }
                .padding(20)
                .frame(maxWidth: 720)
            }
            .background(Color.white.ignoresSafeArea())
            .navigationTitle("关键词本地试用")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var resultSection: some View {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            EmptyStateView(systemImage: "text.cursor", title: "等待输入", detail: "输入文本后立即在本机匹配，不会发送网络请求。")
        } else if matches.isEmpty && customMatches.isEmpty {
            EmptyStateView(systemImage: "checkmark.circle", title: "没有关键词命中", detail: "这不代表其他账号行为规则也不会过滤该内容。")
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("命中 \(matches.count + customMatches.count) 条")
                    .font(.headline)
                ForEach(matches) { rule in
                    SandboxMatch(title: rule.note ?? rule.id, subtitle: "公共规则 · \(rule.categoryTitle)", pattern: rule.pattern)
                }
                ForEach(customMatches) { rule in
                    SandboxMatch(title: "自定义关键词", subtitle: rule.isRegex ? "正则表达式" : "文本包含", pattern: rule.pattern)
                }
            }
        }
    }

    private static func matches(pattern: String, isRegex: Bool, text: String) -> Bool {
        if isRegex {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return false }
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            return regex.firstMatch(in: text, range: range) != nil
        }
        return text.range(of: pattern, options: .caseInsensitive) != nil
    }
}

private struct SandboxMatch: View {
    let title: String
    let subtitle: String
    let pattern: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(subtitle).font(.caption).foregroundStyle(.kxcSecondary)
            Text(pattern)
                .font(.caption.monospaced())
                .foregroundStyle(.kxcSecondary)
                .lineLimit(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.kxcMint.opacity(0.45), in: RoundedRectangle(cornerRadius: 13))
    }
}
