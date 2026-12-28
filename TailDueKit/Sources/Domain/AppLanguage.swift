import Foundation

/// The languages the app has all its texts in.
public enum AppLanguage: String, CaseIterable, Sendable {
    case english = "en", hindi = "hi"

    /// The one iOS picks for somebody with these languages, the most wanted first. English when the app has none of them.
    public init(for languages: [String]) {
        let found = Bundle.preferredLocalizations(from: AppLanguage.allCases.map(\.rawValue), forPreferences: languages).first
        self = found.flatMap(AppLanguage.init) ?? .english
    }
}
