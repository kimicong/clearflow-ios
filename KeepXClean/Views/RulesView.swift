import SwiftUI

struct RulesView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var section = 0
    @State private var query = ""
    @State private var category = "all"
    @State private var showKeywordEditor = false
    @State private var showDomainEditor = false

    private let categories = [
        ("all", "全部"), ("cliche", "烂梗营销"), ("crypto", "币圈"),
        ("follow", "互关"), ("nsfw", "色情"), ("scam", "诈骗"),
    ]

    private var filteredRules: [BuiltinRule] {
        RuleCatalog.shared.filter { rule in
            (category == "all" || rule.packCategory == category) &&
            (query.isEmpty || (rule.note ?? "").localizedCaseInsensitiveContains(query) || rule.pattern.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PageTitle(title: "过滤规则", subtitle: "所有匹配都在设备本地完成")
                Picker("规则类型", selection: $section) {
                    Text("公共").tag(0)
                    Text("关键词").tag(1)
                    Text("域名").tag(2)
                    Text("语种").tag(3)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                content
            }
            .frame(maxWidth: 920)
            .background(Color.kxcBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showKeywordEditor) { KeywordEditor().environmentObject(store) }
            .sheet(isPresented: $showDomainEditor) { DomainEditor().environmentObject(store) }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch section {
        case 0: builtinRules
        case 1: customRules
        case 2: domainRules
        default: languageRules
        }
    }

    private var builtinRules: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.kxcSecondary)
                TextField("搜索 45 条公共规则", text: $query)
            }
            .padding(12)
            .background(.white, in: RoundedRectangle(cornerRadius: 13))
            .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.0) { item in
                        Button(item.1) { category = item.0 }
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(category == item.0 ? Color.kxcGreen : Color.white, in: Capsule())
                            .foregroundStyle(category == item.0 ? Color.white : Color.kxcSecondary)
                    }
                }
                .padding(.horizontal, 20)
            }
            .padding(.vertical, 12)
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(filteredRules) { rule in
                        BuiltinRuleRow(rule: rule, enabled: !store.settings.disabledBuiltinRuleIDs.contains(rule.id)) { enabled in
                            store.mutate { settings in
                                settings.disabledBuiltinRuleIDs.removeAll { $0 == rule.id }
                                if !enabled { settings.disabledBuiltinRuleIDs.append(rule.id) }
                            }
                        }
                    }
                    if filteredRules.isEmpty {
                        EmptyStateView(systemImage: "magnifyingglass", title: "没有匹配规则", detail: "换一个关键词或分类试试。")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
    }

    private var customRules: some View {
        ScrollView {
            VStack(spacing: 14) {
                RuleSectionHeader(title: "自定义关键词", detail: "支持普通文本和正则表达式，仅匹配推文正文。", button: "添加") {
                    showKeywordEditor = true
                }
                if store.settings.customKeywords.isEmpty {
                    EmptyStateView(systemImage: "text.badge.plus", title: "还没有自定义关键词", detail: "例如添加剧透词、短期热点词或你不想看到的营销话术。")
                } else {
                    ForEach(store.settings.customKeywords) { item in
                        EditableRuleRow(title: item.pattern, subtitle: item.isRegex ? "正则表达式" : "文本包含", enabled: item.enabled, onToggle: { enabled in
                            store.mutate { settings in
                                if let index = settings.customKeywords.firstIndex(where: { $0.id == item.id }) {
                                    settings.customKeywords[index].enabled = enabled
                                }
                            }
                        }, onDelete: {
                            store.mutate { $0.customKeywords.removeAll { $0.id == item.id } }
                        })
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var domainRules: some View {
        ScrollView {
            VStack(spacing: 14) {
                RuleSectionHeader(title: "外链域名过滤", detail: "精确匹配根域名及其子域名，不会误伤只包含相同文字的正常链接。", button: "添加") {
                    showDomainEditor = true
                }
                if store.settings.domains.isEmpty {
                    EmptyStateView(systemImage: "link.badge.plus", title: "还没有域名规则", detail: "输入 spam-example.com 即可过滤该域名及子域名链接。")
                } else {
                    ForEach(store.settings.domains) { item in
                        EditableRuleRow(title: item.domain, subtitle: "根域名与子域名", enabled: item.enabled, onToggle: { enabled in
                            store.mutate { settings in
                                if let index = settings.domains.firstIndex(where: { $0.id == item.id }) {
                                    settings.domains[index].enabled = enabled
                                }
                            }
                        }, onDelete: {
                            store.mutate { $0.domains.removeAll { $0.id == item.id } }
                        })
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var languageRules: some View {
        ScrollView {
            VStack(spacing: 16) {
                SectionCard {
                    Text("公共规则语种包").font(.headline)
                    Text("默认启用通用、英文和中文规则。关闭某个语种包后，该包内所有公共规则都会停用。")
                        .font(.caption).foregroundStyle(.kxcSecondary)
                    ForEach(RuleLanguage.groups, id: \.0) { item in
                        Toggle(item.1, isOn: Binding(
                            get: { store.settings.enabledCloudLangGroups.contains(item.0) },
                            set: { enabled in
                                store.mutate { settings in
                                    settings.enabledCloudLangGroups.removeAll { $0 == item.0 }
                                    if enabled { settings.enabledCloudLangGroups.append(item.0) }
                                }
                            }
                        ))
                    }
                }
                SectionCard {
                    Toggle("启用推文语种过滤", isOn: Binding(
                        get: { store.settings.languageFilterEnabled },
                        set: { value in store.mutate { $0.languageFilterEnabled = value } }
                    ))
                    Picker("过滤方式", selection: Binding(
                        get: { store.settings.languageFilterMode },
                        set: { value in store.mutate { $0.languageFilterMode = value } }
                    )) {
                        Text("仅保留所选").tag("allow")
                        Text("屏蔽所选").tag("block")
                    }
                    .pickerStyle(.segmented)
                    ForEach(RuleLanguage.tweetLanguages, id: \.0) { item in
                        Toggle(item.1, isOn: Binding(
                            get: { store.settings.languageFilterLanguages.contains(item.0) },
                            set: { enabled in
                                store.mutate { settings in
                                    settings.languageFilterLanguages.removeAll { $0 == item.0 }
                                    if enabled { settings.languageFilterLanguages.append(item.0) }
                                }
                            }
                        ))
                        .disabled(!store.settings.languageFilterEnabled)
                    }
                    Text("纯图片、视频、代码和无法识别语种的内容会按原引擎规则豁免。")
                        .font(.caption).foregroundStyle(.kxcSecondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }
}

private enum RuleLanguage {
    static let groups = [
        ("universal", "通用"), ("zh", "中文"), ("en", "English"),
        ("ja", "日本語"), ("ko", "한국어"), ("es", "Español"),
        ("pt", "Português"), ("fr", "Français"), ("de", "Deutsch"), ("ru", "Русский"),
    ]
    static let tweetLanguages = [
        ("zh", "中文"), ("en", "English"), ("ja", "日本語"), ("ko", "한국어"),
        ("es", "Español"), ("fr", "Français"), ("de", "Deutsch"), ("pt", "Português"),
        ("ru", "Русский"), ("ar", "العربية"), ("hi", "हिन्दी"), ("th", "ไทย"),
        ("vi", "Tiếng Việt"), ("id", "Bahasa Indonesia"), ("tr", "Türkçe"),
    ]
}

private struct BuiltinRuleRow: View {
    let rule: BuiltinRule
    let enabled: Bool
    let onToggle: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(rule.note ?? rule.id).font(.subheadline.weight(.medium)).foregroundStyle(.kxcInk)
                    Text("\(rule.categoryTitle) · \(rule.languageTitle)\(rule.onlyInReplies == true ? " · 仅评论区" : "")")
                        .font(.caption).foregroundStyle(.kxcSecondary)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { enabled }, set: onToggle)).labelsHidden()
            }
            Text(rule.pattern)
                .font(.caption2.monospaced())
                .foregroundStyle(.kxcSecondary)
                .lineLimit(1)
        }
        .padding(15)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black.opacity(0.04)))
    }
}

private struct RuleSectionHeader: View {
    let title: String
    let detail: String
    let button: String
    let action: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline)
                Text(detail).font(.caption).foregroundStyle(.kxcSecondary).lineSpacing(2)
            }
            Spacer()
            Button(button, action: action).buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 4)
    }
}

private struct EditableRuleRow: View {
    let title: String
    let subtitle: String
    let enabled: Bool
    let onToggle: (Bool) -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.subheadline.weight(.medium)).lineLimit(2)
                Text(subtitle).font(.caption).foregroundStyle(.kxcSecondary)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { enabled }, set: onToggle)).labelsHidden()
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
        }
        .padding(15)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct KeywordEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: SettingsStore
    @State private var pattern = ""
    @State private var isRegex = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("规则内容") {
                    TextField("例如：剧透关键词", text: $pattern, axis: .vertical)
                        .lineLimit(3...6)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Toggle("使用正则表达式", isOn: $isRegex)
                }
                Section("文本规则不区分大小写。正则最多 200 个字符，只在本机编译和匹配。") { }
            }
            .navigationTitle("添加关键词")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        if let message = store.addKeyword(pattern: pattern, isRegex: isRegex) {
                            error = message
                        } else {
                            dismiss()
                        }
                    }
                }
            }
            .alert("无法添加", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("好") { error = nil }
            } message: { Text(error ?? "") }
        }
    }
}

private struct DomainEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: SettingsStore
    @State private var domain = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("外链域名") {
                    TextField("spam-example.com", text: $domain)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                Section("可以粘贴完整 URL，保存时会自动提取域名。") { }
            }
            .navigationTitle("添加域名")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        if let message = store.addDomain(domain) {
                            error = message
                        } else {
                            dismiss()
                        }
                    }
                }
            }
            .alert("无法添加", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("好") { error = nil }
            } message: { Text(error ?? "") }
        }
    }
}
