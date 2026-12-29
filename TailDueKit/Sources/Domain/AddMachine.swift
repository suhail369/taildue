import Foundation

/// Adding a pet and recording a dose: who it is for, what was given and when, and the next date.
///
///     pet ──▶ sticker ──▶ next ──▶ saved
///                record ──────────▶ saved     ("Record as given", where the item is known)
///                next ────────────▶ saved     ("Add the next date", where the item and its doses are known)
///
/// Moving past `pet`, `next` and `record` waits for storage. If that fails, the step stays and says so.
public enum AddMachine {
    public enum Step: String, Codable, Sendable { case pet, sticker, next, record, saved }
    public enum ItemChoice: String, CaseIterable, Codable, Sendable { case rabies, deworming, tickAndFlea, typed }
    public enum Work: Equatable, Sendable { case idle, saving(UUID, then: Step), failed }
    public enum Missing: Equatable, Sendable { case name, kind, photo, item, itemName, dose(DoseDraft.Missing) }

    public struct Saved: Equatable, Sendable {
        public let item: TrackedItem
        /// Empty when the owner only noted when the first dose is due.
        public let given: Day?
        public let next: Day?
        /// A newer dose is recorded already, and that one keeps setting the next date.
        public let isOlder: Bool
        let undo: [Records.Change]
        let cameFrom: Step
    }

    public struct State: Equatable, Codable, Sendable {
        public internal(set) var step: Step
        let start: Step
        public let petID: UUID
        public internal(set) var pet: Pet?
        public internal(set) var name = ""
        public internal(set) var kind: Pet.Kind?
        public internal(set) var tint: PetTint
        public internal(set) var photo = PhotoDraft()
        /// Known from the start when recording a dose of something already tracked.
        public internal(set) var item: TrackedItem?
        public internal(set) var choice: ItemChoice?
        public internal(set) var itemName = ""
        public internal(set) var dose = DoseDraft()
        /// The booklet photo the owner reads the dates from. It is in the booklet already, so it outlives this dose.
        public internal(set) var page: UUID?
        public internal(set) var work = Work.idle
        public internal(set) var saved: Saved?

        /// Where the owner is, such as 2 of 3. Adding to a pet that exists has one step less.
        public var progress: (step: Int, of: Int)? {
            let all: [Step] = start == .pet ? [.pet, .sticker, .next] : start == .sticker ? [.sticker, .next] : []
            return all.firstIndex(of: step).map { ($0 + 1, all.count) }
        }

        public var canGoBack: Bool { step != start && (step == .sticker || step == .next) }

        /// Screens that open already filled in have nothing worth keeping, and must not touch the pet's draft.
        var hasDraft: Bool { pet != nil && (start == .pet || start == .sticker) }

        /// Without the pet, which `resume` takes from the records: it may have changed since.
        private enum CodingKeys: CodingKey { case step, start, petID, name, kind, tint, item, choice, itemName, dose, page }
    }

    public struct Context: Sendable {
        let today: Day
        let now: Date
        let records: Records
        let newID: @Sendable () -> UUID

        public init(clock: AppClock, records: Records) {
            today = clock.today
            now = clock.now()
            newID = clock.newID
            self.records = records
        }
    }

    public enum Event: Equatable, Sendable {
        case name(String), kind(Pet.Kind), tint(PetTint), photo(PhotoDraft.Event)
        case choose(ItemChoice), itemName(String)
        case when(DoseDraft.When), next(DoseDraft.Next?)
        case giver(DoseDraft.Giver), smallPrint(SmallPrint)
        case page(UUID?)
        case forward, back, undo
        /// One page often has several stickers.
        case nextFromSamePage
        /// Goes on although the next date has passed. Names the date, so the owner agrees to the one on screen and no other.
        case recordMissed(Day)
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        case store([Records.Change], request: UUID)
        case keepDraft(State, pet: UUID)
        case dropDraft(pet: UUID)
        case close
    }

    // MARK: Starting

    public static func newPet(id: UUID, tint: PetTint) -> State { State(step: .pet, start: .pet, petID: id, tint: tint) }

    public static func newSticker(for pet: Pet, page: UUID? = nil) -> State {
        State(step: .sticker, start: .sticker, petID: pet.id, pet: pet, name: pet.name, kind: pet.kind, tint: pet.tint, photo: PhotoDraft(pet.photo), page: page)
    }

    /// `given` is the day of the visit, when the owner recorded nothing on that day itself.
    public static func record(_ item: TrackedItem, for pet: Pet, today: Day, given: Day? = nil) -> State {
        State(step: .record, start: .record, petID: pet.id, pet: pet, name: pet.name, kind: pet.kind, tint: pet.tint, photo: PhotoDraft(pet.photo), item: item, dose: DoseDraft(when: given.map { $0 == today ? .today($0) : .picked($0) } ?? .today(today)))
    }

    /// Only the date changes: the vet gave it later, or moved it.
    public static func nextDate(of item: TrackedItem, for pet: Pet) -> State {
        State(step: .next, start: .next, petID: pet.id, pet: pet, name: pet.name, kind: pet.kind, tint: pet.tint, photo: PhotoDraft(pet.photo), item: item, dose: DoseDraft(when: .notYet(due: nil)))
    }

    /// A draft from yesterday that said "Today" still means yesterday, and its photo may have been deleted since.
    public static func resume(_ draft: State, pet: Pet, today: Day, records: Records) -> State {
        var state = draft
        if let page = state.page, records.booklet[page] == nil { state.page = nil }
        (state.pet, state.name, state.kind, state.tint, state.photo) = (pet, pet.name, pet.kind, pet.tint, PhotoDraft(pet.photo))
        if case .today(let day) = state.dose.when, day != today { state.dose.when = .picked(day) }
        return state
    }

    // MARK: Running

    public static func missing(_ state: State, today: Day, records: Records) -> Missing? {
        func dose(_ missing: DoseDraft.Missing?) -> Missing? { missing.map(Missing.dose) }
        switch state.step {
        case .pet: return state.name.trimmed.isEmpty ? .name : state.kind == nil ? .kind : state.photo.isAdding ? .photo : nil
        case .sticker:
            guard let choice = state.choice else { return .item }
            return choice == .typed && state.itemName.trimmed.isEmpty ? .itemName : dose(state.dose.missingWhen(today: today))
        case .next: return dose(state.dose.missingNext(today: today, newest: newest(state, records)))
        case .record: return dose(state.dose.missingWhen(today: today) ?? state.dose.missingNext(today: today, newest: newest(state, records)))
        case .saved: return nil
        }
    }

    /// The day of the newest dose already recorded of what is being added.
    public static func newest(_ state: State, _ records: Records) -> Day? {
        known(state, records).flatMap { records.doses(of: $0.id).first?.given }
    }

    /// The vet whose name goes with the dose. The links are read now, because a vet may have been added since the draft.
    public static func vet(_ state: State, today: Day, records: Records) -> Vet? {
        records.pets[state.petID].flatMap { state.dose.vet(of: $0, today: today) }.flatMap { records.vets[$0] }
    }

    public static func handle(_ event: Event, in old: State, context: Context) -> (State, [Effect]) {
        var state = old
        if case .saving(let request, let goal) = old.work {
            // While saving, only the answer to that very request counts. Everything else is a double tap.
            switch event {
            case .stored(request):
                state.work = .idle
                state.step = goal
                if goal == .saved { return (state, state.hasDraft ? [.dropDraft(pet: state.petID)] : []) }
                state.saved = nil
                return (state, keep(state))
            case .notStored(request):
                state.work = .failed
                if old.step != .saved { state.saved = nil }
                return (state, [])
            default: return (old, [])
            }
        }
        switch event {
        case .stored, .notStored: return (old, [])
        case .name(let name): state.name = name
        case .kind(let kind): state.kind = kind
        case .tint(let tint): state.tint = tint
        case .photo(let event): state.photo.handle(event)
        case .choose(let choice): state.choice = choice
        case .itemName(let name): state.itemName = name
        case .when(let when):
            // Changing between "given" and "not yet" makes the old next date meaningless.
            if case .notYet = when, !state.dose.isNotYet { state.dose.next = nil }
            state.dose.when = when
        case .next(let next): state.dose.next = next
        case .giver(let giver): state.dose.giver = giver
        case .smallPrint(let print): state.dose.smallPrint = print
        case .page(let page): state.page = page
        case .nextFromSamePage:
            guard old.step == .saved, let pet = old.pet else { return (old, []) }
            return (newSticker(for: pet, page: old.page), [])
        case .back:
            switch state.step {
            case .next: state.step = .sticker
            case .sticker where state.start == .pet: state.step = .pet
            default: return (old, [.close])
            }
        case .forward:
            guard missing(old, today: context.today, records: context.records) == nil else { return (old, []) }
            return forward(state, context)
        case .recordMissed(let day):
            guard missing(old, today: context.today, records: context.records) == .dose(.nextInPast), old.dose.nextDue == day else { return (old, []) }
            return forward(state, context)
        case .undo:
            guard let saved = state.saved else { return (old, []) }
            let request = context.newID()
            state.work = .saving(request, then: saved.cameFrom)
            return (state, [.store(saved.undo, request: request)])
        }
        state.work = .idle
        return (state, keep(state))
    }

    private static func keep(_ state: State) -> [Effect] {
        state.hasDraft && (state.step == .sticker || state.step == .next) ? [.keepDraft(state, pet: state.petID)] : []
    }

    private static func forward(_ old: State, _ context: Context) -> (State, [Effect]) {
        var state = old
        let request = context.newID()
        switch old.step {
        case .pet:
            // A pet that is saved already keeps what this step does not ask about, such as its vets.
            var pet = context.records.pets[old.petID] ?? Pet(id: old.petID, name: "", kind: .other, tint: old.tint, added: context.now)
            (pet.name, pet.kind, pet.tint, pet.photo) = (old.name.trimmed, old.kind ?? .other, old.tint, old.photo.photo)
            state.pet = pet
            state.work = .saving(request, then: .sticker)
            return (state, [.store([.savePet(pet)], request: request)])
        case .sticker:
            state.step = .next
            state.work = .idle
            return (state, keep(state))
        case .next, .record:
            let (saved, changes) = recording(old, context)
            state.saved = saved
            state.work = .saving(request, then: .saved)
            return (state, [.store(changes, request: request)])
        case .saved: return (old, [.close])
        }
    }

    private static func chosen(_ state: State) -> (kind: TrackedItem.Kind, name: String) {
        switch state.choice {
        case .deworming: (.deworming, "")
        case .tickAndFlea: (.tickAndFlea, "")
        case .typed: (.vaccine, state.itemName.trimmed)
        case .rabies, nil: (.vaccine, "Rabies")
        }
    }

    /// The same vaccine continues the item that is already there.
    private static func known(_ state: State, _ records: Records) -> TrackedItem? {
        let (kind, name) = chosen(state)
        return state.item ?? records.items(of: state.petID).first { $0.isSame(kind: kind, name: name) }
    }

    /// What to store, and how to take it back.
    private static func recording(_ state: State, _ context: Context) -> (Saved, [Records.Change]) {
        let known = known(state, context.records), (kind, name) = chosen(state)
        let isOlder = state.dose.isOlder(than: newest(state, context.records))
        var item = known ?? TrackedItem(id: context.newID(), petID: state.petID, kind: kind, name: name)
        let next = state.dose.nextDue
        func saved(undo: [Records.Change]) -> Saved { Saved(item: item, given: state.dose.given, next: next, isOlder: isOlder, undo: undo, cameFrom: state.step) }

        if let given = state.dose.given {
            let dose = Dose(id: context.newID(), itemID: item.id, given: given, nextDue: next, recorded: context.now, photo: state.page, vet: vet(state, today: context.today, records: context.records)?.title,
                            smallPrint: state.dose.smallPrint?.tidy ?? SmallPrint())
            return known == nil ? (saved(undo: [.deleteItem(item.id)]), [.saveItem(item), .saveDose(dose)]) : (saved(undo: [.deleteDose(dose.id)]), [.saveDose(dose)])
        }
        // Not given yet, but there are older doses: the new date belongs to the newest of them.
        if let known, let newest = context.records.doses(of: known.id).first {
            var changed = newest
            changed.nextDue = next
            return (saved(undo: [.saveDose(newest)]), [.saveDose(changed)])
        }
        item.firstDue = next
        return (saved(undo: [known.map(Records.Change.saveItem) ?? .deleteItem(item.id)]), [.saveItem(item)])
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
