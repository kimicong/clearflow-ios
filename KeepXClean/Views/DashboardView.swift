import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: SettingsStore
    @Binding var selectedTab: Int
    @State private var showSandbox = false
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 17) {
                    PageTitle(title: "今天，清净一点", subtitle: "净流 ClearFlow · Safari 本地过滤器")
                    statusCard
                    presetCard
                    statsRow
                    controlsCard
                    privacyCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
                .frame(maxWidth: 780)
            }
            .background(Color.kxcBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showSandbox) {
                KeywordSandboxView().environmentObject(store)
            }
        }
        .onReceive(timer) { _ in store.refreshActivity() }
    }

    private var statusCard: some View {
        SectionCard {
            HStack(spacing: 14) {
                BrandMark(size: 56)
                VStack(alignment: .leading, spacing: 5) {
                    Text(store.settings.enabled ? "净空引擎已开启" : "净空引擎已暂停")
                        .font(.headline)
                        .foregroundStyle(.kxcInk)
                    Text(store.settings.enabled ? "本地规则就绪 · 等待 Safari 过滤" : "刷新 X 页面后停止过滤")
                        .font(.caption)
                        .foregroundStyle(.kxcSecondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.settings.enabled },
                    set: { value in store.mutate { $0.enabled = value } }
                ))
                .labelsHidden()
            }
            HStack(spacing: 10) {
                Button {
                    SafariSettings.openExtensionPreferences()
                } label: {
                    Label("启用 Safari 扩展", systemImage: "safari")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.kxcGreen)
                Button {
                    selectedTab = 3
                } label: {
                    Label("应用设置", systemImage: "gearshape")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.kxcGreen)
            }
        }
    }

    private var presetCard: some View {
        SectionCard {
            Text("过滤强度").font(.headline).foregroundStyle(.kxcInk)
            HStack(spacing: 9) {
                ForEach(FilterPreset.allCases) { preset in
                    Button {
                        store.mutate { $0.preset = preset }
                    } label: {
                        VStack(spacing: 5) {
                            Text(preset.title).font(.subheadline.weight(.semibold))
                            Text(preset == .light ? "克制" : preset == .standard ? "推荐" : "强滤")
                                .font(.caption2)
                        }
                        .foregroundStyle(store.settings.preset == preset ? Color.white : Color.kxcInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(store.settings.preset == preset ? Color.kxcGreen : Color.kxcMint.opacity(0.55), in: RoundedRectangle(cornerRadius: 13))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text(store.settings.preset.subtitle)
                .font(.caption)
                .foregroundStyle(.kxcSecondary)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            DashboardStat(value: store.stats.todayCount, title: "今日过滤", icon: "sparkles")
            DashboardStat(value: store.stats.totalBlocked, title: "累计过滤", icon: "checkmark.shield")
        }
    }

    private var controlsCard: some View {
        SectionCard {
            HStack {
                Text("命中规则后").font(.headline).foregroundStyle(.kxcInk)
                Spacer()
                Picker("显示方式", selection: Binding(
                    get: { store.settings.interceptionMode },
                    set: { value in store.mutate { $0.interceptionMode = value } }
                )) {
                    ForEach(InterceptionMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }
            Text("折叠模式保留恢复入口；无痕隐藏会直接移除命中的内容。")
                .font(.caption)
                .foregroundStyle(.kxcSecondary)
            Divider()
            Button {
                showSandbox = true
            } label: {
                Label("试用关键词规则", systemImage: "play.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    private var privacyCard: some View {
        SectionCard {
            Label("只在本机执行", systemImage: "lock.shield")
                .font(.headline)
                .foregroundStyle(.kxcGreen)
            Text("不注册账号，不上传推文、Cookie 或浏览历史。扩展没有远程规则订阅，配置和最近 200 条记录均保存在设备共享沙盒中。")
                .font(.subheadline)
                .foregroundStyle(.kxcSecondary)
                .lineSpacing(4)
        }
    }
}

private struct DashboardStat: View {
    let value: Int
    let title: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).foregroundStyle(.kxcGreen)
            Text(value.formatted()).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(.kxcInk)
            Text(title).font(.caption).foregroundStyle(.kxcSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(17)
        .background(.kxcCard, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.black.opacity(0.045)))
    }
}
