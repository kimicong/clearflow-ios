import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var page = 0

    var body: some View {
        ZStack {
            Color.kxcBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    BrandMark(size: 42)
                    Text("ClearFlow").font(.title3.bold()).foregroundStyle(.kxcInk)
                    Spacer()
                    Text("\(page + 1) / 3").font(.subheadline).foregroundStyle(.kxcSecondary)
                }
                .padding(24)

                TabView(selection: $page) {
                    welcome.tag(0)
                    privacy.tag(1)
                    setup.tag(2)
                }
                #if os(iOS)
                .tabViewStyle(.page(indexDisplayMode: .never))
                #else
                .tabViewStyle(.automatic)
                #endif

                if page < 2 {
                    Button("继续") {
                        withAnimation { page += 1 }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                } else {
                    VStack(spacing: 12) {
                        Button("打开系统设置") {
                            store.mutate { $0.onboardingCompleted = true }
                            SafariSettings.openExtensionPreferences()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        Button("先完成设置，稍后手动开启") {
                            store.mutate { $0.onboardingCompleted = true }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.kxcSecondary)
                    }
                    .padding(.horizontal, 24)
                }
            }
            .padding(.bottom, 28)
            .frame(maxWidth: 680)
        }
    }

    private var welcome: some View {
        VStack(spacing: 24) {
            Spacer()
            BrandMark(size: 116)
            VStack(spacing: 14) {
                Text("让 X 重新清净")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.kxcInk)
                Text("过滤推广、水军、引流与低质回复，\n把时间和注意力还给真正重要的内容。")
                    .font(.body)
                    .foregroundStyle(.kxcSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
            }
            Spacer()
        }
        .padding(.horizontal, 28)
    }

    private var privacy: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()
            Text("本地优先，\n不把浏览内容交给云端")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.kxcInk)
                .padding(.bottom, 8)
            OnboardingFeature(icon: "cpu", title: "确定性规则引擎", detail: "复用开源 KeepXClean 规则与 45 条多语种公共规则。")
            OnboardingFeature(icon: "network.slash", title: "零新增数据请求", detail: "只处理 Safari 已接收的 X 响应，不轮询账号、不上传推文。")
            OnboardingFeature(icon: "hand.raised.fill", title: "误伤可恢复", detail: "折叠内容可随时展开，也能一键把账号加入白名单。")
            Spacer()
        }
        .padding(.horizontal, 30)
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 25) {
            Spacer()
            Text("最后一步：\n在 Safari 中启用")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.kxcInk)
            SetupStep(number: "1", text: "打开系统设置，找到 Safari > 扩展")
            SetupStep(number: "2", text: "开启净流 ClearFlow，并允许访问 x.com")
            SetupStep(number: "3", text: "回到 Safari 打开 x.com，刷新页面")
            Text("扩展只申请 X / Twitter 网站权限。以后可在本 App 中随时调整过滤强度。")
                .font(.footnote)
                .foregroundStyle(.kxcSecondary)
                .lineSpacing(3)
            Spacer()
        }
        .padding(.horizontal, 30)
    }
}

private struct OnboardingFeature: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.kxcGreen)
                .frame(width: 42, height: 42)
                .background(.kxcMint, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline).foregroundStyle(.kxcInk)
                Text(detail).font(.subheadline).foregroundStyle(.kxcSecondary).lineSpacing(3)
            }
        }
    }
}

private struct SetupStep: View {
    let number: String
    let text: String

    var body: some View {
        HStack(spacing: 14) {
            Text(number)
                .font(.headline)
                .foregroundStyle(.kxcGreen)
                .frame(width: 32, height: 32)
                .background(.kxcMint, in: Circle())
            Text(text).font(.body).foregroundStyle(.kxcInk)
        }
    }
}
