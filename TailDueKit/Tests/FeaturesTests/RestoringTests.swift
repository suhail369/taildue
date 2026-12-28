import Domain
@testable import Features
import Foundation
import Testing

/// The phone has to hear how a restore ended, because only then it knows which records to keep.
struct RestoringTests {
    @Test(arguments: [false, true]) func thePhoneHearsHowItEnded(isFull: Bool) async throws {
        let reminders = SlowReminders(), place = OneBackup(), app = MadeUp.app(reminders, store: OneStore(isFull: isFull), backups: place)
        let opening = Task { await app.open() }
        await reminders.isAsked()
        reminders.answer(.off)
        await opening.value

        app.backup.send(.picked(.beforeRestore))
        while app.backup.restore.content == nil { await Task.yield() }
        app.backup.send(.replace)
        while app.backup.restore.isReplacing { await Task.yield() }
        while place.said.count < 2 { await Task.yield() }
        #expect(place.said == ["prepared, keeping Kaju", isFull ? "failed, keeping Kaju" : "worked, keeping Kaju"])
        #expect(app.records.pets.values.map(\.name) == [isFull ? "Kaju" : "Loki"])
    }
}
