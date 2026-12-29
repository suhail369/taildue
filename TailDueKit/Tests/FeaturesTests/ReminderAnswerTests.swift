import Domain
@testable import Features
import Foundation
import Testing

/// From a button on a reminder to what the phone is given to ring.
struct ReminderAnswerTests {
    @Test func inAWeekStillRingsOnTheMorningOfAVisit() async throws {
        let phone = PlannedReminders(), app = MadeUp.app(phone)
        let rabies = try #require(MadeUp.records.items.keys.first), tomorrow = MadeUp.today.adding(days: 1)
        await app.open()
        try await app.save([app.records.booking(rabies, on: tomorrow)])
        await app.answer(ReminderReply(.inAWeek, about: [rabies]))

        #expect(phone.notices.prefix(2).map(\.day) == [tomorrow, MadeUp.today.adding(days: 7)])
        #expect(phone.notices.first?.items == [rabies])
    }

    @Test func inAWeekIsQuietUntilThenWithoutAVisit() async throws {
        let phone = PlannedReminders(), app = MadeUp.app(phone)
        let rabies = try #require(MadeUp.records.items.keys.first)
        await app.open()
        await app.answer(ReminderReply(.inAWeek, about: [rabies]))

        #expect(phone.notices.first?.day == MadeUp.today.adding(days: 7))
    }
}

/// Reminders are allowed, and nothing rings. It holds what the phone was given last.
@MainActor private final class PlannedReminders: ReminderCenter {
    private(set) var notices: [Notice] = []
    nonisolated let limit = 64

    func permission() async -> ReminderPermission { .on }
    func ask() async -> ReminderPermission { .on }
    func replaceAll(with notices: [Notice]) async { self.notices = notices }
    func name(buttons titles: [ReminderReply.Action: String]) {}
    func listen(answer: @escaping @MainActor @Sendable (ReminderReply) async -> Void) {}
}
