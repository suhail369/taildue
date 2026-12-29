import Foundation

/// One visit: several pets, and everything that each of them got. Nothing is recorded before the last step, and then all of it at once.
///
///     pets ──▶ given ──▶ next ──▶ saved
///                  record ──────▶ saved     (several things ticked on a reminder, so what was given is known)
public enum VisitMachine {
    public enum Step: String, Codable, Sendable { case pets, given, next, record, saved }
    public enum Work: Equatable, Sendable { case idle, saving(UUID, then: Step), failed }

    /// One treatment for one pet. It becomes one dose.
    public struct Given: Identifiable, Equatable, Codable, Sendable {
        public struct ID: Hashable, Codable, Sendable {
            public let pet: UUID
            public let treatment: Treatment

            public init(pet: UUID, treatment: Treatment) { (self.pet, self.treatment) = (pet, treatment) }
        }
        public let id: ID
        public internal(set) var next: DoseDraft.Next?
        /// Its fields are open while there is one. Older drafts do not have it.
        public internal(set) var smallPrint: SmallPrint?
    }

    public enum Missing: Equatable, Sendable {
        case pet, dose(DoseDraft.Missing), treatment(pet: UUID), next(Given.ID, DoseDraft.Missing)
        /// Can be right, when a dose was missed. They are stored once the owner says so.
        case passed([Given])
    }

    public struct Saved: Equatable, Sendable {
        public struct Recorded: Identifiable, Equatable, Sendable {
            /// Of the dose.
            public let id: UUID
            public let pet: Pet
            public let item: TrackedItem
            public let next: Day?
            /// A newer dose is recorded already, and that one keeps setting the next date.
            public let isOlder: Bool
        }
        public let day: Day
        public let doses: [Recorded]
        let undo: [Records.Change]
        let cameFrom: Step
    }

    public struct State: Identifiable, Equatable, Codable, Sendable {
        public let id: UUID
        public internal(set) var step: Step
        public let start: Step
        /// The pets to choose from, with those that have something due first.
        public internal(set) var order: [UUID]
        public internal(set) var pets: Set<UUID>
        /// The day and the vet are the same for the whole visit.
        public internal(set) var when: DoseDraft.When?
        public internal(set) var giver: DoseDraft.Giver?
        /// Also of pets that are not ticked any more, so a tick by mistake loses nothing. Ask `doses` for what counts.
        public internal(set) var given: [Given]
        /// A name that is being typed. The field is open while there is one, even an empty one.
        public internal(set) var typing: [UUID: String] = [:]
        /// The booklet photo of this visit, by pet.
        public internal(set) var photos: [UUID: UUID] = [:]
        public internal(set) var work = Work.idle
        public internal(set) var saved: Saved?

        public var progress: (step: Int, of: Int)? { ([.pets, .given, .next] as [Step]).firstIndex(of: step).map { ($0 + 1, 3) } }
        public var canGoBack: Bool { step == .given || step == .next }
        public var day: Day? { DoseDraft(when: when).given }

        private enum CodingKeys: CodingKey { case id, step, start, order, pets, when, giver, given, typing, photos }
    }

    public typealias Context = AddMachine.Context

    public enum Event: Equatable, Sendable {
        case pet(UUID), when(DoseDraft.When), giver(DoseDraft.Giver)
        case treatment(Treatment, pet: UUID)
        /// Without a text the field closes.
        case typing(String?, pet: UUID), addTyped(pet: UUID)
        case photo(UUID?, pet: UUID)
        case next(DoseDraft.Next?, Given.ID), smallPrint(SmallPrint, Given.ID)
        case forward, back, undo
        /// Goes on although these next dates have passed. Names them, so the owner agrees to the ones on screen and no others.
        case recordPassed([Given])
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        case store([Records.Change], request: UUID)
        case keepDraft(State)
        case dropDraft(UUID)
        case close
    }

    // MARK: Running

    public static func missing(_ state: State, today: Day, records: Records) -> Missing? { missing(state.step, state, today, records) }

    static func missing(_ step: Step, _ state: State, _ today: Day, _ records: Records) -> Missing? {
        let when = DoseDraft(when: state.when).missingWhen(today: today).map(Missing.dose)
        switch step {
        case .pets: return state.pets.isEmpty ? .pet : when
        case .given:
            let bare = state.order.first { pet in
                state.pets.contains(pet) && !state.given.contains { $0.id.pet == pet } && (state.typing[pet] ?? "").trimmed.isEmpty
            }
            return bare.map { .treatment(pet: $0) }
        case .next, .record:
            if let when { return when }
            let doses = doses(of: state, records)
            let open = doses.compactMap { given in check(given, in: state, today: today, records: records).map { (given, $0) } }
            if let wrong = open.first(where: { $0.1 != .nextInPast }) { return .next(wrong.0.id, wrong.1) }
            return doses.isEmpty ? .pet : open.isEmpty ? nil : .passed(open.map(\.0))
        case .saved: return nil
        }
    }

    public static func handle(_ event: Event, in old: State, context: Context) -> (State, [Effect]) {
        var state = old
        if case .saving(let request, let goal) = old.work {
            // While saving, only the answer to that very request counts. Everything else is a double tap.
            switch event {
            case .stored(request):
                (state.work, state.step) = (.idle, goal)
                if goal == .saved { return (state, [.dropDraft(state.id)]) }
                state.saved = nil
                return (state, [.keepDraft(state)])
            case .notStored(request):
                state.work = .failed
                if old.step != .saved { state.saved = nil }
                return (state, [])
            default: return (old, [])
            }
        }
        state.work = .idle
        switch event {
        case .stored, .notStored: return (old, [])
        case .undo:
            guard let saved = old.saved else { return (old, []) }
            return store(saved.undo, then: saved.cameFrom, state, context)
        case _ where old.step == .saved: return (old, event == .forward ? [.close] : [])
        case .pet(let pet): if old.order.contains(pet) { state.pets.formSymmetricDifference([pet]) }
        case .when(.notYet): return (old, [])
        case .when(let when): state.when = when
        case .giver(let giver): state.giver = giver
        case .treatment(let treatment, let pet):
            if state.has(treatment, pet) { state.given.removeAll { $0.id.pet == pet && $0.id.treatment.isSame(as: treatment) } }
            else { state.given.append(Given(id: .init(pet: pet, treatment: treatment))) }
        case .typing(let text, let pet): state.typing[pet] = text
        case .addTyped(let pet): state.addTyped(for: pet, context.records)
        case .photo(let photo, let pet): state.photos[pet] = photo
        case .next(let next, let id): if let index = state.given.firstIndex(where: { $0.id == id }) { state.given[index].next = next }
        case .smallPrint(let print, let id): if let index = state.given.firstIndex(where: { $0.id == id }) { state.given[index].smallPrint = print }
        case .back:
            switch old.step {
            case .next: state.step = .given
            case .given: state.step = .pets
            default: return (old, [.close])
            }
        case .forward:
            guard missing(old, today: context.today, records: context.records) == nil else { return (old, []) }
            switch old.step {
            case .pets: state.step = .given
            case .given:
                // A name that is still in its field was given too.
                for pet in state.order where state.pets.contains(pet) { state.addTyped(for: pet, context.records) }
                state.step = .next
            default: return record(state, context)
            }
        case .recordPassed(let passed):
            guard missing(old, today: context.today, records: context.records) == .passed(passed) else { return (old, []) }
            return record(state, context)
        }
        return (state, [.keepDraft(state)])
    }

    private static func store(_ changes: [Records.Change], then goal: Step, _ old: State, _ context: Context) -> (State, [Effect]) {
        var state = old
        let request = context.newID()
        state.work = .saving(request, then: goal)
        return (state, [.store(changes, request: request)])
    }

    /// One change for all doses, so storage keeps every one of them or none.
    private static func record(_ old: State, _ context: Context) -> (State, [Effect]) {
        guard let day = old.day else { return (old, []) }
        var state = old, changes: [Records.Change] = [], recorded: [Saved.Recorded] = []
        let vet = vet(of: old, today: context.today, records: context.records)?.title
        for given in doses(of: old, context.records) {
            guard let pet = context.records.pets[given.id.pet] else { continue }
            let known = item(given.id, context.records), draft = draft(of: given, in: old)
            let item = known ?? TrackedItem(id: context.newID(), petID: pet.id, kind: given.id.treatment.kind, name: given.id.treatment.name)
            if known == nil { changes.append(.saveItem(item)) }
            let dose = Dose(id: context.newID(), itemID: item.id, given: day, nextDue: draft.nextDue, recorded: context.now, photo: old.photos[pet.id], vet: vet, smallPrint: given.smallPrint?.tidy ?? SmallPrint())
            changes.append(.saveDose(dose))
            recorded.append(.init(id: dose.id, pet: pet, item: item, next: dose.nextDue, isOlder: draft.isOlder(than: newest(given.id, context.records))))
        }
        state.saved = Saved(day: day, doses: recorded, undo: context.records.undo(of: changes), cameFrom: old.step)
        return store(changes, then: .saved, state, context)
    }
}

extension VisitMachine.State {
    public func has(_ treatment: Treatment, _ pet: UUID) -> Bool { given.contains { $0.id.pet == pet && $0.id.treatment.isSame(as: treatment) } }

    /// "rabies " ticks the Rabies that is there already.
    mutating func addTyped(for pet: UUID, _ records: Records) {
        let name = (typing[pet] ?? "").trimmed
        typing[pet] = nil
        guard !name.isEmpty else { return }
        let typed = Treatment(.vaccine, name)
        let treatment = VisitMachine.treatments(for: pet, in: self, records).first { $0.isSame(as: typed) } ?? typed
        if !has(treatment, pet) { given.append(.init(id: .init(pet: pet, treatment: treatment))) }
    }
}
