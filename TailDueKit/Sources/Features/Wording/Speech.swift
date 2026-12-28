import Domain
import Foundation
import Observation
import SwiftUI

/// The language of everything the app says.
///
/// iOS fixes the language of an app when it starts. The owner can change it here while the app is open, so each text and date asks this for the language.
/// A view that shows one is drawn again when the language changes.
@Observable final class Speech {
    static let now = Speech()

    private(set) var locale = Locale.autoupdatingCurrent

    func use(_ language: AppLanguage) { locale = Speech.locale(for: language, on: .autoupdatingCurrent) }

    /// The language changes, but not how the owner's region and phone write a date or an hour.
    static func locale(for language: AppLanguage, on phone: Locale) -> Locale {
        guard phone.language.languageCode?.identifier != language.rawValue else { return phone }
        var parts = Locale.Components(locale: phone)
        parts.languageComponents.languageCode = .init(language.rawValue)
        parts.languageComponents.script = nil
        parts.hourCycle = phone.hourCycle
        return Locale(components: parts)
    }
}

extension String {
    /// Use this for every text that is not a `Text`. `String(localized:)` would stay in the language the app was started in.
    init(spoken text: LocalizedStringResource) {
        var text = text
        text.locale = Speech.now.locale
        self.init(localized: text)
    }
}

extension [String] {
    /// Such as "Bruno, Kaju and Mithu".
    var spoken: String { formatted(.list(type: .and).locale(Speech.now.locale)) }
}

extension Date {
    func spoken(_ style: Date.FormatStyle) -> String { formatted(style.locale(Speech.now.locale)) }
}

extension View {
    /// SwiftUI looks up a `Text` in a page's title only once, so it would stay in the old language on a page that was already open.
    func pageTitle(_ text: LocalizedStringResource) -> some View { navigationTitle(String(spoken: text)) }
}
