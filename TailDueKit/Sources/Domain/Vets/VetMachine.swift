import Foundation

/// Adding a vet, or changing one.
///
///     start ──▶ known? ──▶ number? ──▶ address? ──▶ form ──▶ finished     (from Contacts)
///     start ──▶ form ──▶ known? ──▶ finished                              (typed)
///
/// `known` comes up only when a saved vet has the same number, `number` and `address` only when there are several.
public enum VetMachine {
    public enum Step: Equatable, Sendable { case start, known(UUID, isTyped: Bool), number, address, form }
    public enum Work: Equatable, Sendable { case idle, saving(UUID, vet: UUID), failed }

    public struct State: Equatable, Sendable {
        public internal(set) var step: Step
        public internal(set) var draft = VetDraft()
        public internal(set) var ticked: Set<UUID> = []
        public let vetID: UUID
        public let isNew: Bool
        /// The pet this vet was opened for. It gets this one as its usual vet, whatever it had before.
        public let pet: UUID?
        public internal(set) var isFromContacts = false
        public internal(set) var work = Work.idle
        /// The owner said that two vets share a number.
        var allowsSameNumber = false
    }

    public enum Event: Equatable, Sendable {
        case byHand
        case contact(ContactCopy)
        case use(UUID), asNew
        case mainPhone(Int), mainAddress(Int)
        case edit(VetDraft), tick(UUID)
        case save
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        case store([Records.Change], request: UUID)
        /// `isChanged` is off when everything was already as the owner wants it.
        case finish(vet: UUID, isChanged: Bool)
    }

    public struct Context: Sendable {
        let today: Day, records: Records, newID: @Sendable () -> UUID
        public init(clock: AppClock, records: Records) { (today, self.records, newID) = (clock.today, records, clock.newID) }
    }

    // MARK: Starting

    public static func new(id: UUID, for pet: Pet? = nil) -> State {
        State(step: .start, ticked: Set([pet?.id].compactMap(\.self)), vetID: id, isNew: true, pet: pet?.id)
    }

    public static func change(_ vet: Vet, records: Records) -> State {
        State(step: .form, draft: VetDraft(vet), ticked: Set(records.pets(of: vet.id).map(\.id)), vetID: vet.id, isNew: false, pet: nil)
    }

    // MARK: Running

    public static func handle(_ event: Event, in old: State, context: Context) -> (State, [Effect]) {
        var state = old
        if case .saving(let request, let vet) = old.work {
            switch event {
            case .stored(request):
                state.work = .idle
                return (state, [.finish(vet: vet, isChanged: true)])
            case .notStored(request):
                state.work = .failed
                return (state, [])
            default: return (old, [])
            }
        }
        state.work = .idle
        switch event {
        case .stored, .notStored: return (old, [])
        case .byHand: state.step = .form
        case .contact(let contact):
            state.draft.take(contact, on: context.today)
            (state.isFromContacts, state.allowsSameNumber) = (true, false)
            if state.isNew, let owner = context.records.owner(of: contact.phones, except: state.vetID) {
                state.step = .known(owner.id, isTyped: false)
            } else {
                state.step = question(state.draft)
            }
        case .use(let vet):
            guard context.records.vets[vet] != nil else { return (old, []) }
            let pets = Set(context.records.pets(of: vet).map(\.id)).union(state.ticked)
            return store(context.records.linking(vet, to: pets, usualFor: state.pet), vet: vet, state, context)
        case .asNew:
            guard case .known(_, let isTyped) = old.step else { return (old, []) }
            state.allowsSameNumber = true
            state.step = isTyped ? .form : question(state.draft)
            return isTyped ? save(state, context) : (state, [])
        case .mainPhone(let index):
            guard state.draft.phones.indices.contains(index) else { return (old, []) }
            state.draft.makeMain(phone: index)
            if old.step == .number { state.step = state.draft.addresses.count > 1 ? .address : .form }
        case .mainAddress(let index):
            guard state.draft.addresses.indices.contains(index) else { return (old, []) }
            state.draft.makeMain(address: index)
            if old.step == .address { state.step = .form }
        case .edit(let draft): state.draft = draft
        case .tick(let pet): state.ticked.formSymmetricDifference([pet])
        case .save: return save(state, context)
        }
        return (state, [])
    }

    private static func question(_ draft: VetDraft) -> Step { draft.phones.count > 1 ? .number : draft.addresses.count > 1 ? .address : .form }

    private static func save(_ old: State, _ context: Context) -> (State, [Effect]) {
        guard old.step == .form, old.draft.hasName else { return (old, []) }
        var state = old
        let vet = old.draft.vet(old.vetID)
        if old.isNew, !old.allowsSameNumber, let owner = context.records.owner(of: vet.phones, except: vet.id) {
            state.step = .known(owner.id, isTyped: true)
            return (state, [])
        }
        let links = context.records.linking(vet.id, to: old.ticked, usualFor: old.pet.flatMap { old.ticked.contains($0) ? $0 : nil })
        return store((context.records.vets[vet.id] == vet ? [] : [.saveVet(vet)]) + links, vet: vet.id, state, context)
    }

    private static func store(_ changes: [Records.Change], vet: UUID, _ old: State, _ context: Context) -> (State, [Effect]) {
        if changes.isEmpty { return (old, [.finish(vet: vet, isChanged: false)]) }
        var state = old
        let request = context.newID()
        state.work = .saving(request, vet: vet)
        return (state, [.store(changes, request: request)])
    }
}
