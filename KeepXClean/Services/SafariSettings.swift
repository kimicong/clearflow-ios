import SafariServices
import UIKit

enum SafariSettings {
    @MainActor
    static func openExtensionPreferences() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    @MainActor
    static func openX() {
        guard let url = URL(string: "https://x.com") else { return }
        UIApplication.shared.open(url)
    }
}
