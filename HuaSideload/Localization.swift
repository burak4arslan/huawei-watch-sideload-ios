import Foundation

// In-app language (English / Turkish / Spanish / Catalan), chosen from the globe menu on the main screen.
// The first launch follows the phone's language; English is the default for everything else.
//
// Calls stay L("English", "Turkish"). Spanish and Catalan come from the tables in Translations.swift, keyed by the
// English text with %@ in place of each interpolated value. A text missing from a table (e.g. a new one) shows in English.
enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case turkish = "tr"
    case spanish = "es"
    case catalan = "ca"

    static let storageKey = "appLanguage"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .english: return "English"
        case .turkish: return "Türkçe"
        case .spanish: return "Español"
        case .catalan: return "Català"
        }
    }

    static var current: AppLanguage {
        if let saved = UserDefaults.standard.string(forKey: storageKey), let language = AppLanguage(rawValue: saved) {
            return language
        }
        let phone = Locale.preferredLanguages.first ?? "en"
        return allCases.first { phone.hasPrefix($0.rawValue) } ?? .english
    }
}

/// The English text of an L("…") call: the template (with %@ for each value) and the values, so it can be translated.
struct LocalizedText: ExpressibleByStringInterpolation {
    var key: String
    var english: String
    var values: [String]

    init(stringLiteral value: String) {
        key = value
        english = value
        values = []
    }

    init(stringInterpolation: Interpolation) {
        key = stringInterpolation.key
        english = stringInterpolation.english
        values = stringInterpolation.values
    }

    struct Interpolation: StringInterpolationProtocol {
        var key = ""
        var english = ""
        var values: [String] = []

        init(literalCapacity: Int, interpolationCount: Int) {}

        mutating func appendLiteral(_ literal: String) {
            key += literal
            english += literal
        }

        mutating func appendInterpolation<T>(_ value: T) {
            let text = "\(value)"
            key += "%@"
            english += text
            values.append(text)
        }
    }

    func translated(_ table: [String: String]) -> String {
        guard let template = table[key] else { return english }
        guard !values.isEmpty else { return template }
        // Puts the values in place of each %@ (or %1$@, %2$@… when a translation changes their order)
        var result = ""
        var next = 0
        var rest = Substring(template)
        while let percent = rest.firstIndex(of: "%") {
            result += rest[..<percent]
            let after = rest[rest.index(after: percent)...]
            if after.hasPrefix("@") {
                result += next < values.count ? values[next] : ""
                next += 1
                rest = after.dropFirst()
            } else if let dollar = after.firstIndex(of: "$"), let n = Int(after[..<dollar]),
                      after[after.index(after: dollar)...].hasPrefix("@") {
                result += (1...values.count).contains(n) ? values[n - 1] : ""
                rest = after[after.index(dollar, offsetBy: 2)...]
            } else {
                result += "%"
                rest = after
            }
        }
        return result + rest
    }
}

/// Picks the text for the in-app language.
func L(_ english: LocalizedText, _ turkish: String) -> String {
    switch AppLanguage.current {
    case .english: return english.english
    case .turkish: return turkish
    case .spanish: return english.translated(Translations.spanish)
    case .catalan: return english.translated(Translations.catalan)
    }
}

/// For calls that pass a variable instead of a text written in the code.
@_disfavoredOverload
func L(_ english: String, _ turkish: String) -> String {
    L(LocalizedText(stringLiteral: english), turkish)
}

enum AppInfo {
    // CFBundleDisplayName, so a fork or a private build can carry its own name
    static var displayName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "HuaSideload"
    }
}
