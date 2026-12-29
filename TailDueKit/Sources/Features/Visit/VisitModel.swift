import Domain
import Foundation
import Observation

/// Carries out what `VisitMachine` decides.
@Observable public final class VisitModel: Identifiable {
    private(set) var state: VisitMachine.State
    /// The dose whose next date is being asked. The others are one line each, so the page stays short.
    private(set) var asking: VisitMachine.Given.ID?
    let app: AppModel
    /// Its own one for each pet, so photos that are added at the same time never change places.
    @ObservationIgnored private var adders: [UUID: BookletAdder] = [:]

    init(_ start: VisitMachine.State, app: AppModel) {
        (state, self.app) = (start, app)
        if start.step == .next || start.step == .record { asking = firstOpen }
    }

    var doses: [VisitMachine.Given] { VisitMachine.doses(of: state, app.records) }
    var pets: [Pet] { state.order.filter(state.pets.contains).compactMap { app.records.pets[$0] } }
    var vet: Vet? { VisitMachine.vet(of: state, today: app.today, records: app.records) }
    var missing: VisitMachine.Missing? { VisitMachine.missing(state, today: app.today, records: app.records) }
    /// Next dates that have passed, when nothing else is wrong. The owner has to say that they are right.
    var passed: [VisitMachine.Given] { if case .passed(let doses) = missing { doses } else { [] } }
    /// The batch number and product name of the dose that is open.
    var typed: SmallPrint? { state.given.first { $0.id == asking }?.smallPrint }
    var isSaving: Bool { if case .saving = state.work { true } else { false } }
    /// Saving before the photo is there would leave the doses without it.
    var isAddingPhoto: Bool { state.pets.contains { adder(for: $0).state.isAdding } }

    func check(_ given: VisitMachine.Given) -> DoseDraft.Missing? { VisitMachine.check(given, in: state, today: app.today, records: app.records) }

    func adder(for pet: UUID) -> BookletAdder {
        if let adder = adders[pet] { return adder }
        let adder = BookletAdder()
        adders[pet] = adder
        return adder
    }

    func send(_ event: VisitMachine.Event) {
        let before = state.step
        let (next, effects) = VisitMachine.handle(event, in: state, context: .init(clock: app.clock, records: app.records))
        state = next
        for effect in effects {
            switch effect {
            case .store(let changes, let request):
                Task {
                    do {
                        try await app.save(changes)
                        send(.stored(request))
                    } catch { send(.notStored(request)) }
                }
            case .keepDraft(let draft): app.keep(draft)
            case .dropDraft(let id): app.dropVisit(id)
            case .close: close()
            }
        }
        if state.step != before { ask(state.step == .next ? firstOpen : nil) }
        if case .next(_?, let id) = event, let given = doses.first(where: { $0.id == id }), VisitMachine.draft(of: given, in: state).nextDue != nil, check(given) == nil { askNext(after: id) }
    }

    func close() { app.visit = nil }

    func ask(_ id: VisitMachine.Given.ID?) {
        let last = asking
        asking = id
        // A calendar without a day would block the button while nobody can see why. Closed, it means "no date yet".
        if let last, last != id, doses.first(where: { $0.id == last })?.next == .picked(nil) { send(.next(nil, last)) }
    }

    /// What is wrong comes first. That happens when the day of the visit was changed after the next dates were chosen.
    private var firstOpen: VisitMachine.Given.ID? { (doses.first { [.nextTooEarly, .nextDate].contains(check($0)) } ?? doses.first { $0.next == nil })?.id }

    /// Goes on with the one below it, and starts at the top again only when there is none.
    private func askNext(after id: VisitMachine.Given.ID) {
        let doses = doses, index = doses.firstIndex { $0.id == id } ?? 0
        ask((doses[index...] + doses[..<index]).first { $0.next == nil }?.id)
    }
}

extension AppModel {
    /// Goes on with the visit that was not finished, if there is one.
    func startVisit() {
        let draft = openVisits.first { $0.start == .pets }
        visit = VisitModel(draft ?? VisitMachine.new(id: clock.newID(), list: list, records: records, today: today), app: self)
    }

    func goOn(with draft: VisitMachine.State) { visit = VisitModel(draft, app: self) }

    /// Half-finished visits as they are today. One that was recorded in another way since is not shown any more.
    var openVisits: [VisitMachine.State] { visits.compactMap { VisitMachine.resume($0, list: list, records: records, today: today) } }

    /// What the owner ticked. One dose has a screen of its own, several are one visit.
    func record(_ entries: [DueEntry]) {
        guard let first = entries.first else { return }
        openNext { [self] in
            if entries.count == 1 { adding = AddModel(AddMachine.record(first.item, for: first.pet, today: today, given: first.unanswered), app: self); return }
            let items = Set(entries.map(\.id)), started = openVisits.first { visit in
                visit.start == .record && Set(VisitMachine.doses(of: visit, records).compactMap { VisitMachine.item($0.id, records)?.id }) == items
            }
            visit = VisitModel(started ?? VisitMachine.record(id: clock.newID(), entries, today: today), app: self)
        }
    }

    /// When several things were booked for that day, the owner says which of them were given. The one that was tapped is ticked.
    func record(_ entry: DueEntry) {
        let together = list.entries.filter { $0.id == entry.id || entry.plan?.booked != nil && $0.plan?.booked == entry.plan?.booked && $0.isExpected }
        guard together.count > 1 else { return record([entry]) }
        openNext { [self] in booking = BookingModel(BookingMachine.reply(.record, about: together.map(\.id), ticked: entry.id), app: self) }
    }
}
