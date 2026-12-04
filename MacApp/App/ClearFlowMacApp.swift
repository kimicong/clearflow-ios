import AppKit
import SwiftUI

@main
struct ClearFlowMacApp: App {
    @StateObject private var store = SettingsStore()
    @State private var selectedTab = 0

    var body: some Scene {
        WindowGroup {
            MacRootView(selectedTab: $selectedTab)
                .environmentObject(store)
                .tint(.kxcGreen)
                .preferredColorScheme(.light)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("应用设置…") {
                    selectedTab = 3
                }
                .keyboardShortcut(",")
            }
            CommandGroup(after: .sidebar) {
                Button("总览") { selectedTab = 0 }.keyboardShortcut("1")
                Button("规则") { selectedTab = 1 }.keyboardShortcut("2")
                Button("记录") { selectedTab = 2 }.keyboardShortcut("3")
                Button("设置") { selectedTab = 3 }.keyboardShortcut("4")
            }
        }
    }
}

struct MacRootView: View {
    @EnvironmentObject private var store: SettingsStore
    @Binding var selectedTab: Int

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    BrandMark(size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("净流 ClearFlow")
                            .font(.headline)
                            .foregroundStyle(.kxcInk)
                        Text("Safari 本地过滤器")
                            .font(.caption)
                            .foregroundStyle(.kxcSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 30)
                .padding(.bottom, 20)

                List(selection: $selectedTab) {
                    Label("总览", systemImage: "sparkles.rectangle.stack").tag(0)
                    Label("规则", systemImage: "slider.horizontal.3").tag(1)
                    Label("记录", systemImage: "list.bullet.rectangle").tag(2)
                    Label("设置", systemImage: "gearshape").tag(3)
                }
                .listStyle(.sidebar)

                Label("只在本机执行", systemImage: "lock.shield")
                    .font(.caption)
                    .foregroundStyle(.kxcSecondary)
                    .padding(18)
            }
            .background(Color.kxcBackground)
            .frame(width: 230)
        } detail: {
            detailView
                .background(Color.kxcBackground.ignoresSafeArea())
        }
        .navigationSplitViewColumnWidth(min: 210, ideal: 230, max: 250)
        .frame(minWidth: 940, minHeight: 660)
        .sheet(isPresented: Binding(
            get: { !store.settings.onboardingCompleted },
            set: { _ in }
        )) {
            OnboardingView()
                .environmentObject(store)
                .frame(width: 620, height: 570)
                .interactiveDismissDisabled()
        }
        .onOpenURL { url in
            switch url.host {
            case "settings":
                selectedTab = 3
            case "enable":
                selectedTab = 0
                SafariSettings.openExtensionPreferences()
            default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            store.refresh()
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedTab {
        case 0:
            DashboardView(selectedTab: $selectedTab)
        case 1:
            RulesView()
        case 2:
            ActivityView()
        default:
            SettingsView()
        }
    }
}
