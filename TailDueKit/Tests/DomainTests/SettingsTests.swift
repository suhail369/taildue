import Domain
import Foundation
import Testing

struct SettingsTests {
    let today = Day(2026, 12, 28)

    func read(_ json: String) throws -> AppSettings { try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8)) }

    @Test func whatIsChosenIsKept() throws {
        var settings = AppSettings()
        settings.reminders.choose(lead: 30, today: today)
        settings.reminders.choose(hour: 18)
        (settings.trip, settings.unit, settings.appearance) = (.off, .lb, .dark)
        #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings)) == settings)
        #expect(settings.reminders.leadSince == Day(2026, 12, 29) && settings.trip.days == nil)
    }

    /// From an older version, a newer one, or damaged: one choice that cannot be read never costs the others.
    @Test func whatCannotBeReadIsAsAtFirst() throws {
        #expect(try read("{}") == AppSettings())
        #expect(AppSettings().trip.days == 14 && AppSettings().reminders.leadDays == 14 && AppSettings().reminders.hour == 9 && AppSettings().unit == nil && AppSettings().appearance == nil)
        var evening = AppSettings()
        evening.reminders.choose(hour: 18)
        #expect(try read(#"{"trip": 5, "unit": "stone", "appearance": "sepia", "language": "hi", "reminders": {"hour": 18, "leadDays": 400}}"#) == evening)
        var week = AppSettings()
        week.trip = .week
        #expect(try read(#"{"trip": 7, "reminders": {"hour": 24}}"#) == week)
        #expect(try read(#"{"trip": 7, "reminders": 3}"#) == week)
    }

    @Test func onlyARealChangeCounts() {
        var settings = ReminderSettings()
        settings.choose(lead: 14, today: today)
        settings.choose(lead: 5, today: today)
        settings.choose(hour: -1)
        #expect(settings == ReminderSettings())
    }

    /// Whatever is due and whenever the owner changes their mind, there is always a reminder before the last day, and it comes once.
    @Test func moreNoticeNeverMeansLess() {
        for due in 3...60 {
            for old in ReminderSettings.leads {
                for new in ReminderSettings.leads where new != old {
                    var settings = ReminderSettings()
                    settings.choose(lead: old, today: today.adding(days: -100))
                    settings.choose(lead: new, today: today)
                    let list = DueList(ReminderTests.records(due: [today.adding(days: due)]), today: today)
                    // The hour of today has passed already, or it has not.
                    for earliest in [today, today.adding(days: 1)] {
                        let early = ReminderPlan(list, earliest: earliest, settings: settings, limit: 64).reminders.filter { $0.day < today.adding(days: due - 1) }.map(\.day)
                        #expect(early == [today.adding(days: max(due - new, 1))], "due in \(due) days, \(old) changed to \(new)")
                        #expect(settings.daysAhead(for: today.adding(days: due), today: today) == early.first?.days(until: today.adding(days: due)), "the screen promises what comes")
                    }
                    let later = ReminderPlan(list, earliest: today.adding(days: 2), settings: settings, limit: 64).reminders.filter { $0.day < today.adding(days: due - 1) }
                    #expect(later.count == (due - new > 1 ? 1 : 0), "once")
                }
            }
        }
    }
}
