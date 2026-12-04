import SwiftUI

@main
struct KeepXCleanApp: App {
    @StateObject private var store = SettingsStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(.kxcGreen)
                .preferredColorScheme(.light)
                .onChange(of: scenePhase) { phase in
                    if phase == .active { store.refresh() }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(selectedTab: $selectedTab)
                .tag(0)
                .tabItem { Label("总览", systemImage: "sparkles.rectangle.stack") }
            RulesView()
                .tag(1)
                .tabItem { Label("规则", systemImage: "slider.horizontal.3") }
            ActivityView()
                .tag(2)
                .tabItem { Label("记录", systemImage: "list.bullet.rectangle") }
            SettingsView()
                .tag(3)
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
        .background(Color.kxcBackground)
        .sheet(isPresented: Binding(
            get: { !store.settings.onboardingCompleted },
            set: { _ in }
        )) {
            OnboardingView()
                .environmentObject(store)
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
    }
}
