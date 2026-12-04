import AppKit
import SafariServices

enum SafariSettings {
    @MainActor
    static func openExtensionPreferences() {
        SFSafariApplication.showPreferencesForExtension(withIdentifier: SharedRepository.extensionBundleIdentifier) { error in
            guard error == nil else { return }
        }
    }

    @MainActor
    static func openX() {
        guard let url = URL(string: "https://x.com") else { return }
        NSWorkspace.shared.open(url)
    }
}
