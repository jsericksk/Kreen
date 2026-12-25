import Foundation

enum Language: String, CaseIterable, Identifiable {
    case en, pt, es

    static let key = "language"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .en: "English"
        case .pt: "Português"
        case .es: "Español"
        }
    }

    var locale: Locale { Locale(identifier: self == .pt ? "pt_BR" : rawValue) }

    /// The language chosen in Settings, or else the system's.
    static var current: Language {
        if let saved = UserDefaults.standard.string(forKey: key), let language = Language(rawValue: saved) {
            return language
        }
        return Language(rawValue: String(Locale.preferredLanguages.first?.prefix(2) ?? "en")) ?? .en
    }
}

/// Picks the text for the current language. All three are required, so none can be forgotten.
func tr(_ en: String, _ pt: String, _ es: String) -> String {
    switch Language.current {
    case .en: en
    case .pt: pt
    case .es: es
    }
}
