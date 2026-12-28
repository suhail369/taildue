import Domain
import Foundation
import Testing

struct SharedBackupTests {
    let first = UUID(), second = UUID(), file = URL(filePath: "/TailDue.zip")

    /// Whether a file has to be made after each event.
    func run(_ work: inout SharedBackup, _ events: SharedBackup.Event...) -> [Bool] { events.map { work.handle($0) } }

    @Test func aSecondTapDoesNotStartAgain() {
        var work = SharedBackup()
        #expect(run(&work, .asked(request: first), .asked(request: second), .made(file, request: first)) == [true, false, false])
        #expect(work.work == .ready(file))
        #expect(run(&work, .handedOver, .asked(request: second)) == [false, true])
    }

    @Test func onlyTheAnswerToTheLastTapCounts() {
        var work = SharedBackup()
        _ = run(&work, .asked(request: first), .made(file, request: second))
        #expect(work.work == .making(first))
        _ = run(&work, .notMade(request: first))
        #expect(work.work == .failed)
        #expect(run(&work, .asked(request: second)) == [true], "trying again")
    }
}
