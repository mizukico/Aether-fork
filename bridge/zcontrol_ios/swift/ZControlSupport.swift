import Foundation

// MARK: - The game a session belongs to

/// What the overlay needs to know about the game it decorates: an identifier for its saved state (which edge the bar was
/// left on, where the guide was) and a title for the log. Nothing else about the game is reachable from this layer.
struct ZGameSession {
    var id: String
    var title: String

    init(id: String, title: String = "") {
        self.id = id
        self.title = title
    }
}

// MARK: - Strings

/// The overlay's labels. English keys are the strings themselves; a host that ships `zh-Hans.lproj` / `ja.lproj` in its
/// bundle gets its own translations with no code change, and a host with no tables simply shows the key.
enum HubLanguage {
    static func text(_ key: String) -> String {
        let code = Locale.preferredLanguages.first
            .map { Locale(identifier: $0).languageCode ?? "en" } ?? "en"
        let language: String
        switch code {
        case "zh": language = "zh-Hans"
        case "ja": language = "ja"
        default: language = "en"
        }
        guard let url = Bundle.main.url(forResource: language, withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }
}
