import Domain
import Foundation
import Testing

struct BookingMachineTests {
    let today = Day(2026, 12, 28)
    let clock = AppClock(now: { Day(2026, 12, 28).date(hour: 12, in: .gmt) }, timeZone: { .gmt }, newID: { UUID() })
    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
    let rabies: TrackedItem, worms: TrackedItem

    init() {
        rabies = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies", firstDue: Day(2026, 12, 23))
        worms = TrackedItem(id: UUID(), petID: bruno.id, kind: .deworming, name: "", firstDue: Day(2027, 1, 2))
    }

    var records: Records { Records(pets: [bruno], items: [rabies, worms], doses: []) }

    /// Runs the events, lets storage say yes, and lists everything else that happens.
    func run(_ start: BookingMachine.State, _ records: inout Records, _ events: BookingMachine.Event...) -> (state: BookingMachine.State, effects: [BookingMachine.Effect]) {
        var state = start, happened: [BookingMachine.Effect] = [], waiting = events
        while !waiting.isEmpty {
            let (next, effects) = BookingMachine.handle(waiting.removeFirst(), in: state, context: .init(clock: clock, records: records))
            state = next
            for effect in effects {
                if case .store(let changes, let request) = effect {
                    records.apply(changes)
                    waiting.insert(.stored(request), at: 0)
                } else { happened.append(effect) }
            }
        }
        return (state, happened)
    }

    func entry(_ item: TrackedItem, _ records: Records, on day: Day? = nil) -> DueEntry { DueList(records, today: day ?? today).entries.first { $0.id == item.id }! }

    @Test func fromCallToBooked() {
        var records = records
        let visit = Day(2027, 1, 4)
        let (asking, first) = run(BookingMachine.overview(of: [rabies.id]), &records, .call([rabies.id]))
        guard case .dial([rabies.id], let request)? = first.first else { Issue.record("no call"); return }
        #expect(asking.step == .asking && records == self.records)
        let (_, effects) = run(asking, &records, .callAnswered(request, isPossible: true), .booked, .day(visit), .save)
        #expect(effects == [.tell(.booked(visit)), .close])
        #expect(entry(rabies, records).state == .booked(visit, inDays: 7) && entry(rabies, records).next == Day(2026, 12, 23), "the due date stays")
        #expect(entry(worms, records).plan == nil)
    }

    @Test func aCallThatDidNotWorkIsNeverABooking() {
        var records = records
        let asking = run(BookingMachine.overview(of: [rabies.id]), &records, .call([rabies.id])).state
        guard case .asked(let request) = asking.call else { Issue.record("no request"); return }
        #expect(run(asking, &records, .callAnswered(UUID(), isPossible: false)).state.call == asking.call, "the answer to an older call")
        #expect(run(asking, &records, .callAnswered(request, isPossible: false)).state.call == .notPossible)
        #expect(run(asking, &records, .notYet).effects == [.close] && records == self.records, "not yet changes nothing")
        #expect(run(asking, &records, .save).effects.isEmpty && records == self.records)
    }

    @Test func noAnswerAsksAgainTomorrow() {
        var records = records
        let (_, effects) = run(BookingMachine.overview(of: [rabies.id]), &records, .call([rabies.id]), .noAnswer)
        #expect(effects.suffix(2) == [.tell(.tomorrow), .close])
        #expect(entry(rabies, records).state == .overdue(days: 5), "it stays due")
        #expect(entry(rabies, records).plan?.again == Day(2026, 12, 29))
    }

    @Test func aDayThatHasPassedCannotBeBooked() {
        var records = records
        let state = run(BookingMachine.reply(.book, about: [rabies.id]), &records, .day(Day(2026, 12, 27)), .save)
        #expect(state.state.step == .day && state.effects.isEmpty && records == self.records)
    }

    @Test func severalThingsAreTickedByTheOwner() {
        var records = records
        let list = BookingMachine.reply(.record, about: [rabies.id, worms.id])
        #expect(list.step == .choosing(.record) && list.chosen.isEmpty)
        #expect(run(list, &records, .go).effects.isEmpty, "nothing is ticked")
        #expect(run(list, &records, .tick(worms.id), .tick(rabies.id), .go).effects == [.record([rabies.id, worms.id])], "in the order of the list")
        _ = run(BookingMachine.reply(.book, about: [rabies.id, worms.id]), &records, .tick(worms.id), .go, .day(today), .save)
        #expect(entry(worms, records).state == .booked(today, inDays: 0) && entry(rabies, records).plan == nil)
    }

    @Test func oneCallCanBookSeveral() {
        let visit = Day(2027, 1, 4), both = [rabies.id, worms.id]
        var records = records
        let asked = run(BookingMachine.overview(of: both), &records, .call(both), .booked).state
        #expect(asked.step == .choosing(.book) && asked.chosen == Set(both), "the vet may have had time for only one")
        #expect(run(asked, &records, .go, .day(visit), .save).effects == [.tell(.booked(visit)), .close])
        #expect(entry(rabies, records).plan?.booked == visit && entry(worms, records).plan?.booked == visit)
        records = self.records
        _ = run(asked, &records, .tick(worms.id), .go, .day(visit), .save)
        #expect(entry(rabies, records).plan?.booked == visit && entry(worms, records).plan == nil)
        records = self.records
        _ = run(BookingMachine.overview(of: both), &records, .call(both), .noAnswer)
        #expect(entry(rabies, records).plan?.again == Day(2026, 12, 29) && entry(worms, records).plan?.again == Day(2026, 12, 29))
        records = self.records
        _ = run(BookingMachine.trip(both), &records, .go, .day(visit), .save)
        #expect(entry(worms, records).plan?.booked == visit)
    }

    @Test func backGoesOneStep() {
        var records = records
        let both = [rabies.id, worms.id]
        let day = run(BookingMachine.overview(of: both), &records, .call(both), .call(both), .booked, .tick(worms.id), .go, .day(today)).state
        let ticks = run(day, &records, .back).state, question = run(ticks, &records, .back).state, start = run(question, &records, .back).state
        #expect(ticks.step == .choosing(.book) && ticks.chosen == [rabies.id] && ticks.day == nil, "the ticks are as they were left")
        #expect(question.step == .asking && question.chosen == Set(both) && question.call != .none)
        #expect(start.step == .overview && start.call == .none && !start.canGoBack, "calling again is not another step")
        #expect(run(BookingMachine.overview(of: both), &records, .pickDay(worms.id), .back).state.step == .overview)
        #expect(run(BookingMachine.trip(both), &records, .back).effects == [.close])
        #expect(records == self.records)
    }

    @Test func aPassedVisitIsAskedAbout() {
        var records = records
        records.apply([records.booking(rabies.id, on: Day(2026, 12, 27))])
        #expect(entry(rabies, records).unanswered == Day(2026, 12, 27) && entry(rabies, records).state == .overdue(days: 5))
        #expect(run(BookingMachine.overview(of: [rabies.id]), &records, .pickDay(rabies.id)).state.day == nil, "the old day is not offered again")
        let (state, effects) = run(BookingMachine.overview(of: [rabies.id]), &records, .notBooked(rabies.id))
        #expect(state.step == .overview && effects.isEmpty && entry(rabies, records).unanswered == nil && entry(rabies, records).state == .overdue(days: 5))
    }

    // MARK: How long a plan lives

    @Test func recordingTheDoseEndsThePlanAndUndoBringsItBack() {
        var records = records
        records.apply([records.booking(rabies.id, on: Day(2027, 1, 4))])
        let dose = Dose(id: UUID(), itemID: rabies.id, given: today, nextDue: Day(2027, 12, 28), recorded: .distantPast)
        records.apply([.saveDose(dose)])
        #expect(records.plan(of: rabies.id) == nil && entry(rabies, records).state == .later)
        records.apply([.deleteDose(dose.id)])
        #expect(entry(rabies, records).state == .booked(Day(2027, 1, 4), inDays: 7))
    }

    @Test func anOldPageOrACorrectedDateDoesNotEndIt() {
        var newest = Dose(id: UUID(), itemID: rabies.id, given: Day(2026, 1, 1), nextDue: Day(2027, 1, 1), recorded: .distantPast)
        var records = Records(pets: [bruno], items: [rabies], doses: [newest])
        records.apply([records.booking(rabies.id, on: Day(2027, 1, 4))])
        newest.nextDue = Day(2027, 1, 3)
        records.apply([.saveDose(newest), .saveDose(Dose(id: UUID(), itemID: rabies.id, given: Day(2025, 1, 1), nextDue: nil, recorded: .distantFuture))])
        #expect(records.plan(of: rabies.id)?.booked == Day(2027, 1, 4))
    }

    @Test func bookingEndsRemindMeLater() {
        var records = records
        records.apply([records.reminding(rabies.id, on: Day(2027, 1, 4))])
        records.apply([records.booking(rabies.id, on: Day(2027, 1, 10))])
        #expect(records.plan(of: rabies.id)?.again == nil)
        records.apply([records.reminding(rabies.id, on: Day(2027, 1, 16))])
        #expect(records.plan(of: rabies.id)?.booked == Day(2027, 1, 10), "remind me in a week does not cancel the visit")
    }

    @Test func aVisitTakesItsPlaceInTheList() {
        var records = records
        records.apply([records.booking(rabies.id, on: Day(2027, 1, 4))])
        #expect(DueList(records, today: today).entries.map(\.id) == [worms.id, rabies.id])
        #expect(DueList(records, today: Day(2027, 1, 5)).entries.map(\.id) == [rabies.id, worms.id], "the open question comes first")
    }
}
