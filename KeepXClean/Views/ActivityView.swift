import SwiftUI

struct ActivityView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var filter = "all"
    @State private var confirmClear = false
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    private var ruleIDs: [String] {
        Array(Set(store.logs.map(\.ruleId))).sorted()
    }

    private var filteredLogs: [FilterEvent] {
        filter == "all" ? store.logs : store.logs.filter { $0.ruleId == filter }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PageTitle(title: "净空记录", subtitle: "最近 200 条 · 只保存在本机")
                HStack {
                    ActivityNumber(value: store.stats.todayCount, label: "今日")
                    ActivityNumber(value: store.logs.count, label: "已记录")
                    ActivityNumber(value: store.stats.byRule.count, label: "规则类型")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                if !ruleIDs.isEmpty {
                    Picker("规则", selection: $filter) {
                        Text("全部规则").tag("all")
                        ForEach(ruleIDs, id: \.self) { id in
                            Text(Self.ruleTitle(id)).tag(id)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }
                if filteredLogs.isEmpty {
                    Spacer()
                    EmptyStateView(systemImage: "wind", title: store.logs.isEmpty ? "这里还很安静" : "当前筛选没有记录", detail: store.logs.isEmpty ? "在 Safari 打开 X 后，命中的过滤规则会显示在这里。" : "切换到全部规则查看其他记录。")
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 11) {
                            ForEach(filteredLogs) { event in
                                EventRow(event: event)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 26)
                    }
                }
            }
            .frame(maxWidth: 780)
            .background(Color.kxcBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if !store.logs.isEmpty {
                    HStack {
                        Spacer()
                        Button("清空记录") { confirmClear = true }
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .background(Color.kxcBackground)
                }
            }
            .confirmationDialog("清空全部净空记录和统计？", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("清空", role: .destructive) { store.clearActivity() }
                Button("取消", role: .cancel) { }
            }
        }
        .onReceive(timer) { _ in store.refreshActivity() }
    }

    static func ruleTitle(_ id: String) -> String {
        let titles = [
            "local_blocklist": "本地账号黑名单", "keyword": "自定义关键词",
            "cloud_keyword": "公共关键词", "promoted_ad": "推广广告",
            "reply_spam": "评论区水评", "impersonation": "高仿账号",
            "engagement_bait": "互动引流", "tag_spam": "标签刷屏",
            "account_quality": "账号质量", "high_frequency_daily": "高频发帖",
            "high_frequency_window": "短时刷屏", "grok_filter": "Grok 互动",
            "domain_filter": "外链域名", "language_filter": "语种过滤",
            "rule_pack": "离线规则包",
        ]
        return titles[id] ?? id
    }
}

private struct ActivityNumber: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value.formatted()).font(.title3.bold()).foregroundStyle(.kxcInk)
            Text(label).font(.caption).foregroundStyle(.kxcSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct EventRow: View {
    let event: FilterEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(ActivityView.ruleTitle(event.ruleId))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.kxcGreen)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(.kxcMint, in: Capsule())
                Spacer()
                Text(event.date, format: .dateTime.month(.abbreviated).day().hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.kxcSecondary)
            }
            if !event.authorScreenName.isEmpty {
                Text("@\(event.authorScreenName)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.kxcInk)
            }
            Text(event.reasonText)
                .font(.caption)
                .foregroundStyle(.kxcSecondary)
            if !event.tweetSnippet.isEmpty {
                Text(event.tweetSnippet)
                    .font(.footnote)
                    .foregroundStyle(.kxcInk)
                    .lineLimit(3)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.kxcBackground, in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(15)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black.opacity(0.04)))
    }
}
