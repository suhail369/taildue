import Domain
import Foundation
import Testing

struct DateRuleTests {
    struct Step: Decodable { let from: Day, step: String, to: Day }
    struct NextDate: Decodable { let why: String, today: Day, given: Day?, newest: Day?, next: Day?, result: String }
    struct State: Decodable { let today: Day, next: Day?, state: String, days: Int? }

    @Test func shortcutsOnlyDoArithmetic() throws {
        for step in try SharedCases.read("day-steps", as: Step.self) {
            let next = try #require(DoseDraft.Next.quick.first { "\($0)" == step.step })
            #expect(DoseDraft(when: .picked(step.from), next: next).nextDue == step.to, "\(step.from.iso) \(step.step)")
        }
    }

    @Test func dueStates() throws {
        for example in try SharedCases.read("due-states", as: State.self) {
            let expected: DueState = switch example.state {
            case "noDate": .noDate
            case "later": .later
            case "today": .today
            case "soon": .soon(days: example.days!)
            default: .overdue(days: example.days!)
            }
            #expect(DueState(next: example.next, today: example.today) == expected)
        }
    }

    @Test func everyDayComesBackFromItsOwnText() {
        var day = Day(1999, 12, 25)
        for _ in 0..<20_000 {
            #expect(Day(iso: day.iso) == day)
            #expect(day.days(until: day.adding(days: 1)) == 1)
            day = day.adding(days: 1)
        }
        #expect(Day(iso: "2027-02-29") == nil)
        #expect(Day(iso: "yesterday") == nil)
    }

    @Test func travellingMovesNoDueDate() throws {
        let india = try #require(TimeZone(identifier: "Asia/Kolkata")), us = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let due = Day(2027, 3, 14)
        #expect(Day(due.date(hour: 9, in: india), in: india) == due)
        #expect(Day(due.date(hour: 9, in: us), in: us) == due)
    }

    @Test func aCalendarWithoutAChosenDayIsNotAnAnswer() {
        let today = Day(2026, 12, 28)
        #expect(DoseDraft().missingWhen(today: today) == .when)
        #expect(DoseDraft(when: .picked(nil)).missingWhen(today: today) == .date)
        #expect(DoseDraft(when: .picked(today.adding(days: 1))).missingWhen(today: today) == .dateInFuture)
        #expect(DoseDraft(when: .today(today), next: .picked(nil)).missingNext(today: today, newest: nil) == .nextDate)
        #expect(DoseDraft(when: .notYet(due: nil)).missingNext(today: today, newest: nil) == .nextDate)
    }

    @Test func aNextDateIsFineTooEarlyOrPassed() throws {
        for example in try SharedCases.read("next-date-checks", as: NextDate.self) {
            let draft = DoseDraft(when: example.given.map { .picked($0) } ?? .notYet(due: example.next), next: example.next.map { .picked($0) })
            let expected: DoseDraft.Missing? = switch example.result {
            case "fine": nil
            case "tooEarly": .nextTooEarly
            default: .nextInPast
            }
            #expect(draft.missingNext(today: example.today, newest: example.newest) == expected, "\(example.why)")
        }
    }
}
