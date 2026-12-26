import Foundation

/// The words of the interface, from lang/*.lproj. The part inside Finder carries the same files.
enum Words {
    static let all = ["en", "ko", "ja", "zh-Hans", "es"]      // the first is for everybody else
    static let names = ["en": "English", "ko": "한국어", "ja": "日本語", "zh-Hans": "简体中文", "es": "Español"]
    /// What is set in the settings window, or else what macOS is in.
    static var code: String {
        let c = UserDefaults.standard.string(forKey: "language") ?? ""
        return all.contains(c) ? c : best(for: Locale.preferredLanguages)
    }
    static func best(for wanted: [String]) -> String {
        for w in wanted {          // one by one, or a language that is missing here would hide the next
            if w.hasPrefix("zh") { return "zh-Hans" }
            if let c = all.first(where: { w == $0 || w.hasPrefix($0 + "-") }) { return c }
        }
        return all[0]
    }
    private static var tables: [String: [String: String]] = [:]
    static func table(_ c: String) -> [String: String] {
        if let t = tables[c] { return t }
        let t = Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: c).flatMap { NSDictionary(contentsOf: $0) as? [String: String] } ?? [:]
        tables[c] = t; return t
    }
}
func tr(_ key: String) -> String { Words.table(Words.code)[key] ?? Words.table("en")[key] ?? key }
func tr(_ key: String, _ x: String) -> String { tr(key).replacingOccurrences(of: "%@", with: x) }
