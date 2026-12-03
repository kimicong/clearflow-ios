import Foundation

enum RuleCatalog {
    static let shared: [BuiltinRule] = {
        guard let url = Bundle.main.url(forResource: "BuiltinRules", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rules = try? JSONDecoder().decode([BuiltinRule].self, from: data) else {
            return []
        }
        return rules
    }()
}
