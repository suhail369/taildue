import Foundation

/// What a visit begins with, and what its screens read from the records.
extension VisitMachine {
    /// Ticks what is due now. The owner sees every tick again before anything is recorded.
    public static func new(id: UUID, list: DueList, records: Records, today: Day) -> State {
        let expected = list.entries.filter(\.isExpected), order = order(list, records)
        return State(id: id, step: .pets, start: .pets, order: order, pets: order.count == 1 ? Set(order) : Set(expected.map(\.pet.id)),
                     when: .today(today), given: expected.map { Given(id: .init(pet: $0.pet.id, treatment: $0.item.treatment)) })
    }

    /// The owner ticked these already. The day of a booked visit that has passed is filled in, unless they were booked for different days.
    public static func record(id: UUID, _ entries: [DueEntry], today: Day) -> State {
        let days = Set(entries.map(\.unanswered)), pets = unique(entries.map(\.pet.id))
        return State(id: id, step: .record, start: .record, order: pets, pets: Set(pets), when: days.count == 1 ? days.first!.map { .picked($0) } ?? .today(today) : .picked(nil),
                     given: entries.map { Given(id: .init(pet: $0.pet.id, treatment: $0.item.treatment)) })
    }

    /// A draft as it is today. Empty when nothing is left of it, because everything in it was recorded or deleted in another way.
    public static func resume(_ draft: State, list: DueList, records: Records, today: Day) -> State? {
        var state = draft
        let here = order(list, records)
        state.order = draft.start == .pets ? here : draft.order.filter(here.contains)
        state.pets.formIntersection(state.order)
        state.photos = draft.photos.filter { records.booklet[$0.value] != nil }
        // Yesterday's "Today" still means yesterday.
        if case .today(let day) = state.when, day != today { state.when = .picked(day) }
        // A calendar that was open without a day chosen says nothing.
        for index in state.given.indices where state.given[index].next == .picked(nil) { state.given[index].next = nil }
        state.given.removeAll { given in item(given.id, records).map { item in records.doses(of: item.id).contains { $0.given == draft.day } } ?? false }
        if state.start == .record { return doses(of: state, records).isEmpty ? nil : state }
        if state.pets.isEmpty && !draft.pets.isEmpty { return nil }
        // Something may be missing now that was there before, such as a pet or what it got.
        let before: [Step] = state.step == .next ? [.pets, .given] : state.step == .given ? [.pets] : []
        if let open = before.first(where: { missing($0, state, today, records) != nil }) { state.step = open }
        return state
    }

    private static func order(_ list: DueList, _ records: Records) -> [UUID] {
        unique(list.entries.filter { $0.isUrgent && !$0.item.isLicence }.map(\.pet.id) + records.petsByName.filter { $0.archived == nil }.map(\.id))
    }

    private static func unique(_ ids: [UUID]) -> [UUID] {
        var seen: Set<UUID> = []
        return ids.filter { seen.insert($0).inserted }
    }

    // MARK: Reading

    /// What the pet gets already, then what most pets get, then what was typed for this visit.
    public static func treatments(for pet: UUID, in state: State, _ records: Records) -> [Treatment] {
        (records.treatments(of: pet).map(\.treatment) + Treatment.usual + state.given.filter { $0.id.pet == pet }.map(\.id.treatment)).reduce(into: []) { list, one in
            if !list.contains(where: one.isSame) { list.append(one) }
        }
    }

    /// Everything that will be recorded, in the order of the screens.
    public static func doses(of state: State, _ records: Records) -> [Given] {
        state.order.filter(state.pets.contains).flatMap { pet in
            treatments(for: pet, in: state, records).compactMap { one in state.given.first { $0.id.pet == pet && $0.id.treatment.isSame(as: one) } }
        }
    }

    public static func draft(of given: Given, in state: State) -> DoseDraft { DoseDraft(when: state.when, next: given.next) }

    public static func check(_ given: Given, in state: State, today: Day, records: Records) -> DoseDraft.Missing? {
        draft(of: given, in: state).missingNext(today: today, newest: newest(given.id, records))
    }

    /// The day of the newest dose already recorded of the same treatment.
    public static func newest(_ id: Given.ID, _ records: Records) -> Day? { item(id, records).flatMap { records.doses(of: $0.id).first?.given } }

    public static func item(_ id: Given.ID, _ records: Records) -> TrackedItem? { records.treatments(of: id.pet).first { $0.treatment.isSame(as: id.treatment) } }

    /// The one vet of the visit. The usual vet is filled in only for a visit of today, and only when the pets do not have different ones.
    public static func vet(of state: State, today: Day, records: Records) -> Vet? {
        guard let day = state.day else { return nil }
        switch state.giver {
        case .nobodyNoted: return nil
        case .vet(let id): return records.vets[id]
        case nil:
            let usual = Set(state.pets.compactMap { records.pets[$0]?.usualVet })
            return day == today && usual.count == 1 ? records.vets[usual.first!] : nil
        }
    }
}
