import SafariServices

final class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
    private let repository = SharedRepository.shared

    func beginRequest(with context: NSExtensionContext) {
        guard let item = context.inputItems.first as? NSExtensionItem,
              let userInfo = item.userInfo as? [String: Any],
              let message = userInfo[SFExtensionMessageKey] as? [String: Any],
              let type = message["type"] as? String else {
            context.completeRequest(returningItems: nil)
            return
        }

        switch type {
        case "getState":
            complete(context, payload: statePayload())
        case "recordLogs":
            if let rawLogs = message["logs"], JSONSerialization.isValidJSONObject(rawLogs),
               let data = try? JSONSerialization.data(withJSONObject: rawLogs),
               let logs = try? JSONDecoder().decode([FilterEvent].self, from: data) {
                repository.appendLogs(Array(logs.prefix(100)))
            }
            complete(context, payload: statePayload())
        case "addWhitelist":
            if let handle = message["handle"] as? String,
               handle.range(of: #"^[A-Za-z0-9_]{1,15}$"#, options: .regularExpression) != nil {
                repository.updateSettings { settings in
                    settings.blocklistHandles.removeAll { $0.caseInsensitiveCompare(handle) == .orderedSame }
                    if !settings.whitelistHandles.contains(where: { $0.caseInsensitiveCompare(handle) == .orderedSame }) {
                        settings.whitelistHandles.append(handle)
                    }
                }
            }
            complete(context, payload: statePayload())
        default:
            complete(context, payload: ["error": "Unsupported message"])
        }
    }

    private func statePayload() -> [String: Any] {
        let settings = repository.loadSettings()
        let stats = repository.loadStats()
        let encoder = JSONEncoder()
        guard let settingsData = try? encoder.encode(settings),
              let statsData = try? encoder.encode(stats),
              let settingsObject = try? JSONSerialization.jsonObject(with: settingsData),
              let statsObject = try? JSONSerialization.jsonObject(with: statsData) else {
            return ["error": "Unable to read local state"]
        }
        return ["settings": settingsObject, "stats": statsObject]
    }

    private func complete(_ context: NSExtensionContext, payload: [String: Any]) {
        let response = NSExtensionItem()
        response.userInfo = [SFExtensionMessageKey: payload]
        context.completeRequest(returningItems: [response])
    }
}
