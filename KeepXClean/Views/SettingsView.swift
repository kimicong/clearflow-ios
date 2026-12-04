import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var handleList: HandleListKind?
    @State private var showPrivacy = false
    @State private var showLicense = false
    @State private var confirmReset = false

    private let features = [
        FeatureItem(id: "hidePromotedAds", title: "推广广告", detail: "移除 X 标识的推广帖", icon: "rectangle.badge.minus"),
        FeatureItem(id: "replySpam", title: "评论区水评", detail: "低质量回复、复读与仿冒识别", icon: "bubble.left.and.exclamationmark.bubble.right"),
        FeatureItem(id: "engagementBait", title: "互动引流", detail: "口令抽奖、互关与诱导回复", icon: "person.2.badge.gearshape"),
        FeatureItem(id: "highFrequency", title: "高频刷屏", detail: "真实发布时间滑窗与日发帖频率", icon: "speedometer"),
        FeatureItem(id: "tagSpam", title: "标签刷屏", detail: "过量 #标签 与 $股票标签", icon: "number"),
        FeatureItem(id: "accountQuality", title: "账号质量", detail: "新账号、默认头像与异常关注比", icon: "person.crop.circle.badge.checkmark"),
        FeatureItem(id: "grokFilter", title: "Grok 互动控制", detail: "保护官方 Grok，过滤短召唤", icon: "sparkles"),
        FeatureItem(id: "domainFilter", title: "外链域名过滤", detail: "启用自定义根域名规则", icon: "link"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 17) {
                    PageTitle(title: "设置", subtitle: "细调保护范围与本地数据")
                    featureCard
                    exemptionCard
                    accountCard
                    supportCard
                    aboutCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
                .frame(maxWidth: 780)
            }
            .background(Color.kxcBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $handleList) { kind in
                HandleListView(kind: kind).environmentObject(store)
            }
            .sheet(isPresented: $showPrivacy) { PrivacyPolicyView() }
            .sheet(isPresented: $showLicense) { LicenseView() }
            .confirmationDialog("恢复全部默认设置？", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("恢复默认", role: .destructive) {
                    store.mutate { settings in
                        let completed = settings.onboardingCompleted
                        settings = .initial
                        settings.onboardingCompleted = completed
                    }
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("自定义规则、账号名单和开关将恢复默认；净空记录不会被删除。")
            }
        }
    }

    private var featureCard: some View {
        SectionCard {
            Text("核心过滤模块").font(.headline)
            ForEach(features) { item in
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: item.icon)
                        .foregroundStyle(.kxcGreen)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title).font(.subheadline.weight(.medium))
                        Text(item.detail).font(.caption).foregroundStyle(.kxcSecondary)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { store.settings.isFeatureEnabled(item.id) },
                        set: { enabled in store.mutate { $0.featureFlags[item.id] = enabled } }
                    )).labelsHidden()
                }
                if item.id != features.last?.id { Divider() }
            }
        }
    }

    private var exemptionCard: some View {
        SectionCard {
            Text("智能豁免").font(.headline)
            Toggle("豁免正在关注的账号", isOn: Binding(
                get: { store.settings.isFeatureEnabled("exemptFollowing") },
                set: { value in store.mutate { $0.featureFlags["exemptFollowing"] = value } }
            ))
            Toggle("豁免回关我的账号", isOn: Binding(
                get: { store.settings.isFeatureEnabled("exemptFollowers") },
                set: { value in store.mutate { $0.featureFlags["exemptFollowers"] = value } }
            ))
            Text("个人主页默认只标记、不隐藏博主自己的帖子；书签和通知场景沿用原引擎的安全策略。")
                .font(.caption)
                .foregroundStyle(.kxcSecondary)
        }
    }

    private var accountCard: some View {
        SectionCard {
            Text("账号名单").font(.headline)
            Text("保存 X 用户名即可。扩展在页面数据中看到对应账号后，会使用不可变账号 ID 应用名单。")
                .font(.caption).foregroundStyle(.kxcSecondary)
            Button {
                handleList = .whitelist
            } label: {
                HStack {
                    Label("白名单", systemImage: "checkmark.circle")
                    Spacer()
                    Text("\(store.settings.whitelistHandles.count) 个")
                    Image(systemName: "chevron.right")
                }
            }
            .foregroundStyle(.kxcInk)
            Button {
                handleList = .blocklist
            } label: {
                HStack {
                    Label("本地黑名单", systemImage: "minus.circle")
                    Spacer()
                    Text("\(store.settings.blocklistHandles.count) 个")
                    Image(systemName: "chevron.right")
                }
            }
            .foregroundStyle(.kxcInk)
        }
    }

    private var supportCard: some View {
        SectionCard {
            Button("打开 X 网站", systemImage: "safari") { SafariSettings.openX() }
                .buttonStyle(.bordered)
            Button("打开系统设置", systemImage: "puzzlepiece.extension") { SafariSettings.openExtensionPreferences() }
                .buttonStyle(.bordered)
            Button("隐私政策", systemImage: "hand.raised") { showPrivacy = true }
                .buttonStyle(.bordered)
            Button("恢复默认设置", systemImage: "arrow.counterclockwise") { confirmReset = true }
                .buttonStyle(.bordered)
                .tint(.red)
        }
    }

    private var aboutCard: some View {
        SectionCard {
            HStack {
                BrandMark(size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("ClearFlow for iOS").font(.headline)
                    Text("版本 \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0")")
                        .font(.caption).foregroundStyle(.kxcSecondary)
                }
            }
            Text("基于 MIT 许可的 KeepXClean 开源规则引擎构建。iOS 图标与界面为全新设计。净流 ClearFlow 是独立项目，与 X Corp. 无隶属或背书关系。")
                .font(.caption)
                .foregroundStyle(.kxcSecondary)
                .lineSpacing(3)
            Link("查看原项目源码", destination: URL(string: "https://github.com/KeepXClean/keepxclean")!)
                .font(.subheadline)
            Button("开源许可与致谢") { showLicense = true }
                .font(.subheadline)
        }
    }
}

private struct FeatureItem: Identifiable {
    let id: String
    let title: String
    let detail: String
    let icon: String
}

private enum HandleListKind: Identifiable {
    case whitelist
    case blocklist
    var id: String { self == .whitelist ? "whitelist" : "blocklist" }
}

private struct HandleListView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: SettingsStore
    let kind: HandleListKind
    @State private var input = ""
    @State private var error: String?

    private var keyPath: WritableKeyPath<AppSettings, [String]> {
        kind == .whitelist ? \.whitelistHandles : \.blocklistHandles
    }

    private var handles: [String] { store.settings[keyPath: keyPath] }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                HStack {
                    TextField("X 用户名，例如 example", text: $input)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(12)
                        .background(.kxcBackground, in: RoundedRectangle(cornerRadius: 12))
                    Button("添加") {
                        if let message = store.addHandle(input, to: keyPath) {
                            error = message
                        } else {
                            input = ""
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                if handles.isEmpty {
                    Spacer()
                    EmptyStateView(systemImage: kind == .whitelist ? "checkmark.circle" : "minus.circle", title: "名单为空", detail: "添加用户名后，刷新 X 页面即可应用。")
                    Spacer()
                } else {
                    List {
                        ForEach(handles, id: \.self) { handle in
                            HStack {
                                Text("@\(handle)")
                                Spacer()
                                Button(role: .destructive) {
                                    store.mutate { settings in
                                        settings[keyPath: keyPath].removeAll { $0.caseInsensitiveCompare(handle) == .orderedSame }
                                    }
                                } label: { Image(systemName: "trash") }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Color.white.ignoresSafeArea())
            .navigationTitle(kind == .whitelist ? "账号白名单" : "本地黑名单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
            .alert("无法添加", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("好") { error = nil }
            } message: { Text(error ?? "") }
        }
    }
}

private struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("净流 ClearFlow 采用本地优先设计，不要求账号，不接入分析、广告或跟踪 SDK。")
                        .font(.headline).lineSpacing(4)
                    PrivacySection(title: "处理的数据", text: "Safari 扩展在本机解析 X 网页已经接收的公开时间线与回复数据，用于匹配用户启用的过滤规则。扩展不会读取密码或私信，不会把 X Cookie、授权令牌或完整响应发送给开发者。")
                    PrivacySection(title: "保存在设备上的数据", text: "过滤设置、账号名单、最近 200 条命中记录及聚合统计保存在 iOS App Group 共享沙盒中。记录包含用户名、规则原因和最多 140 字的内容摘要，用于在 App 中展示。你可以在“记录”页面随时清空。")
                    PrivacySection(title: "网络与第三方", text: "本 App 没有自有服务器，不下载远程规则，不上传浏览内容。你访问 X 时，X 仍会按照其自身隐私政策处理正常网络请求；净流 ClearFlow 不会额外替代或扩大这些请求。")
                    PrivacySection(title: "权限", text: "扩展仅申请 x.com、twitter.com 网站访问权限和原生消息权限。原生消息只用于 App 与扩展在本机交换配置和统计。原生 X 静音、拉黑与社区举报功能默认关闭且未在 iOS 版提供。")
                    PrivacySection(title: "你的控制", text: "你可以停用扩展、恢复默认设置、清空记录，或卸载 App 删除本机数据。卸载 App 与扩展后，共享沙盒中的设置和记录会由系统移除。")
                    Text("生效日期：2026 年 12 月 3 日")
                        .font(.caption).foregroundStyle(.kxcSecondary)
                }
                .padding(22)
            }
            .navigationTitle("隐私政策")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
        }
    }
}

private struct PrivacySection: View {
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.headline).foregroundStyle(.kxcGreen)
            Text(text).font(.subheadline).foregroundStyle(.kxcSecondary).lineSpacing(4)
        }
    }
}

private struct LicenseView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("KeepXClean upstream").font(.title2.bold())
                    Text("Copyright © 2026 KeepXClean contributors")
                    Text("本应用复用原项目的确定性规则引擎、GraphQL 解析器与公共规则。上述组件依据 MIT License 使用；完整许可随应用源代码一并提供。")
                    Text("Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the “Software”), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:\n\nThe above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.\n\nTHE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.")
                        .font(.caption.monospaced())
                        .lineSpacing(3)
                }
                .padding(22)
            }
            .navigationTitle("开源许可")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
        }
    }
}
