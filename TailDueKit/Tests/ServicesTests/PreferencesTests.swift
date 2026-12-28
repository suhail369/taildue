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
        PhonePreferences(defaults).settings = settings
        PhonePreferences(defaults).backupOfferAnswered = true
        #expect(PhonePreferences(defaults).settings == settings && PhonePreferences(defaults).backupOfferAnswered && !PhonePreferences(defaults).reminderOfferAnswered)
        defaults.set(Data("not settings".utf8), forKey: "settings")
        #expect(PhonePreferences(defaults).settings == AppSettings())
    }
}
