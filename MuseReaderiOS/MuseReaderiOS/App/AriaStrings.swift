import Foundation

enum AriaStrings {
    nonisolated static let languageOptions = [
        (code: "en", name: "English"),
        (code: "pl", name: "Polski"),
        (code: "de", name: "Deutsch"),
        (code: "fr", name: "Français"),
        (code: "es", name: "Español (España)"),
        (code: "it", name: "Italiano"),
        (code: "nl", name: "Nederlands"),
        (code: "sv", name: "Svenska"),
        (code: "cs", name: "Čeština"),
        (code: "ja", name: "日本語"),
        (code: "ko", name: "한국어"),
        (code: "ru", name: "Русский")
    ]
    nonisolated static let languages = languageOptions.map { $0.code }
    nonisolated private static let languagePreferenceKey = "Aria.InterfaceLanguage"

    /// An empty preference follows the system’s app language.
    nonisolated static var languagePreference: String {
        get {
            let saved = UserDefaults.standard.string(forKey: languagePreferenceKey) ?? ""
            return languages.contains(saved) ? saved : ""
        }
        set {
            if languages.contains(newValue) {
                UserDefaults.standard.set(newValue, forKey: languagePreferenceKey)
            } else {
                UserDefaults.standard.removeObject(forKey: languagePreferenceKey)
            }
            refreshLanguage()
        }
    }

    /// Forgets the resolved language, so the next lookup reads the preference and the
    /// system languages again. Call it when the system language may have changed.
    nonisolated static func refreshLanguage() {
        languageLock.lock()
        cachedLanguage = nil
        languageLock.unlock()
    }

    // Views look up hundreds of strings per update, and on Android reading the system
    // languages is a JNI call, so the resolved language is kept until refreshLanguage().
    nonisolated private static let languageLock = NSLock()
    nonisolated(unsafe) private static var cachedLanguage: String?

    /// The language the interface is shown in, after the preference and the system languages.
    nonisolated static var resolvedLanguage: String { currentLanguage }

    nonisolated private static var currentLanguage: String {
        languageLock.lock()
        let cached = cachedLanguage
        languageLock.unlock()
        if let cached {
            return cached
        }
        let preference = languagePreference
        let resolved = preference.isEmpty ? language(for: preferredLanguages) : preference
        languageLock.lock()
        cachedLanguage = resolved
        languageLock.unlock()
        return resolved
    }

    nonisolated static func language(for preferences: [String]) -> String {
        for preference in preferences {
            let identifier = preference.replacingOccurrences(of: "_", with: "-").lowercased()
            if let language = identifier.split(separator: "-").first.map(String.init),
               languages.contains(language) {
                return language
            }
        }
        return "en"
    }

    nonisolated static func text(_ key: String, _ arguments: String...) -> String {
        format(value(for: key, language: currentLanguage), arguments)
    }

    nonisolated static func count(_ key: String, _ count: Int) -> String {
        let language = currentLanguage
        let category = pluralCategory(for: count, language: language)
        let catalog = catalogs[language]
        let template = catalog?["\(key).\(category)"] ?? catalog?["\(key).other"]
            ?? value(for: "\(key).\(pluralCategory(for: count, language: "en"))", language: "en")
        return format(template, [count.formatted()])
    }

    nonisolated static func pluralCategory(for count: Int, language: String) -> String {
        let magnitude = count.magnitude
        let last = magnitude % 10
        let lastTwo = magnitude % 100
        switch language {
        case "ja", "ko": return "other"
        case "fr": return magnitude < 2 ? "one" : "other"
        case "cs":
            if magnitude == 1 { return "one" }
            return (2...4).contains(magnitude) ? "few" : "other"
        case "pl":
            if magnitude == 1 { return "one" }
            return (2...4).contains(last) && !(12...14).contains(lastTwo) ? "few" : "many"
        case "ru":
            if last == 1 && lastTwo != 11 { return "one" }
            return (2...4).contains(last) && !(12...14).contains(lastTwo) ? "few" : "many"
        default: return magnitude == 1 ? "one" : "other"
        }
    }

    nonisolated static func format(_ template: String, _ arguments: [String]) -> String {
        guard !arguments.isEmpty else { return template }
        var output = ""
        var cursor = template.startIndex
        for match in placeholders.matches(in: template, range: NSRange(template.startIndex..., in: template)) {
            guard let range = Range(match.range, in: template),
                  let number = Range(match.range(at: 1), in: template),
                  let index = Int(template[number]), arguments.indices.contains(index) else { continue }
            output += template[cursor..<range.lowerBound]
            output += arguments[index]
            cursor = range.upperBound
        }
        output += template[cursor...]
        return output
    }

    nonisolated private static let placeholders = try! NSRegularExpression(pattern: #"\{([0-9]+)\}"#)

    nonisolated private static var preferredLanguages: [String] {
        #if os(Android)
        if let tags = AndroidResourceFiles.preferredLanguageTags() {
            return tags.split(separator: ",").map(String.init)
        }
        return Locale.preferredLanguages
        #else
        return Bundle.main.preferredLocalizations + Locale.preferredLanguages
        #endif
    }

    nonisolated private static let catalogs: [String: [String: String]] = {
        var result: [String: [String: String]] = [:]
        for language in languages {
            guard let url = AppResources.url(forResource: language, withExtension: "json",
                                             subdirectory: "AriaLocalization.bundle"),
                  let data = try? Data(contentsOf: url),
                  let catalog = try? JSONDecoder().decode([String: String].self, from: data) else {
                continue
            }
            result[language] = catalog
        }
        return result
    }()

    nonisolated private static func value(for key: String, language: String) -> String {
        catalogs[language]?[key] ?? catalogs["en"]?[key] ?? key
    }
}
