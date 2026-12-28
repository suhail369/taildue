import Domain
import Foundation
import Testing

/// Runs the machine against records in memory, the way the app does.
struct AddRun {
    var state: AddMachine.State
    var records = Records()
    var drafts: [UUID: AddMachine.State] = [:]
    var isClosed = false
    var storageWorks = true
    let clock: AppClock

    init(_ today: Day = Day(2026, 12, 28)) {
        clock = AppClock(now: { today.date(in: .gmt) }, timeZone: { .gmt }, newID: { UUID() })
        state = AddMachine.newPet(id: UUID(), tint: .sky)
    }

    mutating func send(_ events: AddMachine.Event...) {
        for event in events {
            let (next, effects) = AddMachine.handle(event, in: state, context: .init(clock: clock, records: records))
            state = next
            for effect in effects {
                switch effect {
                case .store(let changes, let request):
                    if storageWorks { records.apply(changes) }
                    send(storageWorks ? .stored(request) : .notStored(request))
                case .keepDraft(let draft, let pet): drafts[pet] = draft
                case .dropDraft(let pet): drafts[pet] = nil
                case .close: isClosed = true
                }
            }
        }
    }

    mutating func addBruno() { send(.name(" Bruno "), .kind(.dog), .forward) }
    var missing: AddMachine.Missing? { AddMachine.missing(state, today: clock.today, records: records) }
}

struct AddMachineTests {
    let today = Day(2026, 12, 28)

    @Test func fromNothingToTheFirstDose() {
        var run = AddRun()
        #expect(run.missing == .name)
        run.send(.name("  "), .forward)
        #expect(run.state.step == .pet)
        run.addBruno()
        #expect(run.state.step == .sticker && run.records.pets.values.map(\.name) == ["Bruno"])
        #expect(run.missing == .item)
        run.send(.choose(.typed))
        #expect(run.missing == .itemName)
        run.send(.choose(.rabies), .when(.picked(nil)), .forward)
        #expect(run.state.step == .sticker, "an untouched date wheel does not count")
        run.send(.when(.picked(Day(2026, 3, 14))), .forward, .next(.oneYear), .forward)
        #expect(run.state.step == .saved && run.state.saved?.next == Day(2027, 3, 14))
        #expect(DueList(run.records, today: today).entries.map(\.next) == [Day(2027, 3, 14)])
        #expect(run.drafts.isEmpty)
    }

    @Test func undoRemovesTheDoseAndKeepsTheAnswers() {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.today(today)), .forward, .next(.oneYear), .forward, .undo)
        #expect(run.state.step == .next && run.state.dose.next == .oneYear)
        #expect(run.records.items.isEmpty && run.records.doses.isEmpty && run.records.pets.count == 1)
        run.send(.forward)
        #expect(run.records.doses.count == 1)
    }

    @Test func closingHalfwayKeepsPetAndAnswers() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.deworming), .when(.today(today)))
        let pet = try #require(run.records.pets.values.first)
        let stored = try JSONDecoder().decode(AddMachine.State.self, from: JSONEncoder().encode(run.drafts[pet.id]))
        let tomorrow = AddMachine.resume(stored, pet: pet, today: today.adding(days: 1), records: run.records)
        #expect(tomorrow.choice == .deworming)
        #expect(tomorrow.dose.when == .picked(today), "yesterday's Today is still yesterday")
    }

    @Test func failedSaveRecordsNothingAndCanBeTriedAgain() {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.today(today)), .forward)
        run.storageWorks = false
        run.send(.forward)
        #expect(run.state.work == .failed && run.state.step == .next && run.state.saved == nil)
        #expect(run.records.doses.isEmpty)
        run.storageWorks = true
        run.send(.forward)
        #expect(run.state.step == .saved && run.records.doses.count == 1)
    }

    @Test func doubleTapAndLateAnswersCountOnce() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.today(today)), .forward)
        let context = AddMachine.Context(clock: run.clock, records: run.records)
        let (saving, first) = AddMachine.handle(.forward, in: run.state, context: context)
        let (same, second) = AddMachine.handle(.forward, in: saving, context: context)
        #expect(first.count == 1 && second.isEmpty && same == saving)
        #expect(AddMachine.handle(.stored(UUID()), in: saving, context: context).0 == saving, "an answer to another request is ignored")
    }

    @Test func sameNameContinuesTheSameItem() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.picked(Day(2026, 1, 20))), .forward, .next(.oneYear), .forward)
        let pet = try #require(run.records.pets.values.first)
        run.state = AddMachine.newSticker(for: pet)
        #expect(run.state.progress?.step == 1 && run.state.progress?.of == 2 && !run.state.canGoBack)
        run.send(.choose(.typed), .itemName("rabies "), .when(.today(today)), .forward, .forward)
        #expect(run.records.items.count == 1 && run.records.doses.count == 2)
    }

    @Test func notGivenYet() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.notYet(due: nil)), .forward)
        #expect(run.missing == .dose(.nextDate))
        run.send(.when(.notYet(due: today.adding(days: -3))), .forward)
        #expect(run.missing == .dose(.nextInPast) && run.records.items.isEmpty, "a date that has passed is not stored without asking")
        run.send(.when(.notYet(due: today.adding(days: 3))), .forward)
        #expect(run.state.saved?.given == nil)
        #expect(DueList(run.records, today: today).entries.map(\.state) == [.soon(days: 3)])

        // Later the vet gives a new date for something that already has doses.
        let pet = try #require(run.records.pets.values.first), item = try #require(run.records.items.values.first)
        run.state = AddMachine.record(item, for: pet, today: today)
        run.send(.next(.oneMonth), .forward)
        run.state = AddMachine.newSticker(for: pet)
        run.send(.choose(.rabies), .when(.notYet(due: Day(2027, 2, 2))), .forward, .forward)
        #expect(run.records.doses.count == 1 && run.records.nextDue(of: item) == Day(2027, 2, 2))
        run.send(.undo)
        #expect(run.records.nextDue(of: item) == Day(2027, 1, 28))
    }

    @Test func theDateCanBeAddedLater() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.today(today)), .forward, .forward)
        #expect(run.state.saved?.next == nil)
        #expect(DueList(run.records, today: today).entries.map(\.state) == [.noDate])
        let pet = try #require(run.records.pets.values.first), item = try #require(run.records.items.values.first)
        run.state = AddMachine.newSticker(for: pet)
        run.send(.choose(.deworming))
        let draft = run.drafts

        run.state = AddMachine.nextDate(of: item, for: pet)
        #expect(run.missing == .dose(.nextDate) && run.state.progress == nil && !run.state.canGoBack)
        run.send(.when(.notYet(due: Day(2027, 12, 28))), .forward)
        #expect(run.records.doses.count == 1 && run.records.nextDue(of: item) == Day(2027, 12, 28))
        #expect(run.drafts == draft, "a half-finished sticker is still there")
        run.send(.undo)
        #expect(run.records.nextDue(of: item) == nil)
    }

    @Test func recordAsGivenReplacesTheOldReminders() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.picked(Day(2025, 12, 31))), .forward, .next(.oneYear), .forward)
        let pet = try #require(run.records.pets.values.first), item = try #require(run.records.items.values.first)
        run.state = AddMachine.record(item, for: pet, today: today)
        #expect(run.missing == nil)
        run.send(.next(.oneYear), .forward)
        let plan = ReminderPlan(DueList(run.records, today: today), earliest: today, settings: ReminderSettings(), limit: 64)
        #expect(plan.reminders.first?.day == Day(2027, 12, 14))
        run.send(.back)
        #expect(run.isClosed)
    }

    @Test func aMissedDateIsStoredOnlyAfterTheOwnerSaysSo() {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.deworming), .when(.picked(today.adding(months: -4))), .forward, .next(.threeMonths), .forward)
        let missed = Day(2026, 11, 28)
        #expect(run.missing == .dose(.nextInPast) && run.records.doses.isEmpty)
        run.send(.recordMissed(missed.adding(days: 1)))
        #expect(run.records.doses.isEmpty, "the owner agreed to another date than the one on screen")
        run.send(.recordMissed(missed))
        #expect(run.state.saved?.next == missed)
        let list = DueList(run.records, today: today)
        #expect(list.entries.map(\.state) == [.overdue(days: 30)])
        let plan = ReminderPlan(list, earliest: today, settings: ReminderSettings(), limit: 64)
        #expect(plan.reminders.first?.lines.map(\.reason) == [.overdue])
        run.send(.undo, .forward)
        #expect(run.state.step == .next && run.records.doses.isEmpty, "after Undo it asks again")
        run.send(.next(.sixMonths), .forward)
        #expect(run.state.saved?.next == Day(2027, 2, 28))
    }

    @Test func agreeingToAMissedDateSkipsNoOtherQuestion() {
        var run = AddRun()
        run.addBruno()
        run.send(.recordMissed(today))
        #expect(run.state.step == .sticker && run.records.items.isEmpty)
        run.send(.choose(.rabies), .when(.today(today)), .forward, .next(.picked(today)), .recordMissed(today))
        #expect(run.missing == .dose(.nextTooEarly) && run.records.doses.isEmpty)
    }

    @Test func anOlderPageNeverMakesAPetOverdue() throws {
        var run = AddRun()
        run.addBruno()
        run.send(.choose(.rabies), .when(.picked(Day(2026, 3, 14))), .forward, .next(.oneYear), .forward)
        #expect(run.state.saved?.isOlder == false)
        let pet = try #require(run.records.pets.values.first), item = try #require(run.records.items.values.first)
        run.state = AddMachine.newSticker(for: pet)
        run.send(.choose(.rabies), .when(.picked(Day(2025, 3, 14))), .forward, .next(.oneYear), .forward)
        #expect(run.state.saved?.isOlder == true && run.records.doses.count == 2)
        #expect(run.records.nextDue(of: item) == Day(2027, 3, 14))

        run.state = AddMachine.nextDate(of: item, for: pet)
        run.send(.when(.notYet(due: Day(2026, 3, 1))), .forward)
        #expect(run.missing == .dose(.nextTooEarly), "a moved date is still after the last dose")
        run.send(.when(.notYet(due: Day(2026, 12, 1))), .recordMissed(Day(2026, 12, 1)))
        #expect(run.state.saved?.isOlder == false && run.records.nextDue(of: item) == Day(2026, 12, 1))
    }

    @Test func aSlowPhotoNeverReplacesANewerOne() {
        var run = AddRun()
        let first = UUID(), second = UUID(), cat = UUID(), dog = UUID()
        run.send(.name("Loki"), .kind(.cat), .photo(.chosen(request: first)), .photo(.chosen(request: second)), .forward)
        #expect(run.missing == .photo && run.records.pets.isEmpty, "the pet waits for its photo")
        run.send(.photo(.kept(photo: cat, request: second)), .photo(.kept(photo: dog, request: first)), .forward)
        #expect(run.records.pets.values.map(\.photo) == [cat])
        run.send(.back, .photo(.chosen(request: first)), .photo(.notKept(request: first)))
        #expect(run.state.photo.work == .failed && run.state.photo.photo == cat, "a failed choice keeps the old photo")
        run.send(.photo(.removed), .forward)
        #expect(run.records.pets.values.map(\.photo) == [nil])
    }

    @Test func goingBack() {
        var run = AddRun()
        run.addBruno()
        #expect(run.state.progress?.step == 2 && run.state.progress?.of == 3 && run.state.canGoBack)
        run.send(.back, .name("Brno"), .forward)
        #expect(run.records.pets.values.map(\.name) == ["Brno"], "renaming does not add a second pet")
        run.send(.back, .back)
        #expect(run.isClosed)
    }
}
