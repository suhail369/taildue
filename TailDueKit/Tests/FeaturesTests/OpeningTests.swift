import Domain
@testable import Features
import Foundation
import Testing

/// What the first screen says before the phone has answered everything, as in the seconds after the phone was started.
struct OpeningTests {
    @Test func whatIsLateIsThereAtOnce() async {
        let reminders = SlowReminders(), app = MadeUp.app(reminders)
        let opening = Task { await app.open() }
        await reminders.isAsked()
        #expect(app.phase == .ready)
        #expect(app.list.entries.map(\.item.title) == ["Rabies"])
        // The phone has not said yet whether reminders are on, so the app must not say that they are off.
        #expect(!app.remindersAreMissing)
        #expect(!app.shouldOfferReminders)

        reminders.answer(.off)
        await opening.value
        #expect(app.remindersAreMissing)
    }

    /// The app was left open overnight.
    @Test func aNewDayCountsAtOnce() async {
        let hours = Hours(), reminders = SlowReminders(), app = MadeUp.app(reminders, now: { MadeUp.today.date(hour: 12, in: .gmt).addingTimeInterval(hours.passed * 3600) })
        let opening = Task { await app.open() }
        await reminders.isAsked()
        reminders.answer(.on)
        await opening.value

        hours.passed = 24
        let refreshing = Task { await app.refresh() }
        await reminders.isAsked()
        #expect(app.today == Day(2030, 6, 11))
        reminders.answer(.on)
        await refreshing.value
    }
}

@MainActor private final class Hours { nonisolated(unsafe) var passed = 0.0 }
