import Domain
import Foundation
import Services
import Testing

struct PreferencesTests {
    @Test func settingsAreThereAfterTheAppWasClosed() throws {
        let name = "taildue-\(UUID())", defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(PhonePreferences(defaults).settings == AppSettings())
        var settings = AppSettings()
        settings.reminders.choose(lead: 21, today: Day(2026, 12, 28))
        settings.unit = .kg
        settings.appearance = .light
        PhonePreferences(defaults).settings = settings
        PhonePreferences(defaults).backupOfferAnswered = true
        #expect(PhonePreferences(defaults).settings == settings && PhonePreferences(defaults).backupOfferAnswered && !PhonePreferences(defaults).reminderOfferAnswered)
        defaults.set(Data("not settings".utf8), forKey: "settings")
        #expect(PhonePreferences(defaults).settings == AppSettings())
    }

    /// The phone's own settings write the same list, so a choice made there counts here too.
    @Test func aLanguageForThisAppAlone() throws {
        let name = "taildue-\(UUID())", defaults = try #require(UserDefaults(suiteName: name)), key = "AppleLanguages"
        defer { defaults.removePersistentDomain(forName: name) }
        let preferences = PhonePreferences(defaults, own: name), ofThePhone = preferences.spoken
        #expect(preferences.language == nil)
        for language in AppLanguage.allCases {
            preferences.language = language
            #expect(preferences.language == language && preferences.spoken == language)
        }
        defaults.set(["hi-IN", "en-IN"], forKey: key)
        #expect(preferences.language == .hindi)
        preferences.language = nil
        #expect(preferences.language == nil && preferences.spoken == ofThePhone && defaults.persistentDomain(forName: name)?[key] == nil)
    }
}
