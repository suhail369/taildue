import Foundation

/// Adding one weight, or changing one.
///
///     form ──▶ surprising? ──▶ saving ──▶ finished
///
/// The question comes up only when the weight is far from the one before it.
public enum WeightMachine {
    public enum Step: Equatable, Sendable { case form, checking(grams: Int, before: Weight) }
    public enum Outcome: Equatable, Sendable { case saved(Weight), deleted(Weight), unchanged }
    public enum Work: Equatable, Sendable { case idle, saving(UUID, Outcome), failed }

    public struct State: Equatable, Sendable {
        public internal(set) var step = Step.form
        public internal(set) var text: String
        public internal(set) var day: Day
        /// The calendar is open.
        public internal(set) var isPickingDay: Bool
        public internal(set) var work = Work.idle
        public let id: UUID
        public let pet: UUID
        /// The weight that is being changed.
        public let old: Weight?
        public let unit: WeightUnit
        public let separator: String

        /// An untouched number keeps its grams. Read back from pounds they could be one or two off.
        public var grams: Int? { old.flatMap { text == unit.text($0.grams, separator: separator) ? $0.grams : nil } ?? unit.grams(in: text) }
        public var isChanged: Bool { old.map { grams != $0.grams || day != $0.day } ?? !text.isEmpty }
    }

    public enum Event: Equatable, Sendable {
        case type(String)
        /// Today or yesterday.
        case day(Day)
        case openCalendar
        /// Tapped in the calendar, which stays open so that the chosen day can be seen.
        case picked(Day)
        case save, delete
        /// The two answers to "Is 42 kg right?"
        case change, keep
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        case store([Records.Change], request: UUID)
        case finish(Outcome)
    }

    public struct Context: Sendable {
        let today: Day, now: Date, records: Records, newID: @Sendable () -> UUID
        public init(clock: AppClock, records: Records) { (today, now, self.records, newID) = (clock.today, clock.now(), records, clock.newID) }
    }

    // MARK: Starting

    public static func new(id: UUID, for pet: UUID, today: Day, unit: WeightUnit, separator: String) -> State {
        State(text: "", day: today, isPickingDay: false, id: id, pet: pet, old: nil, unit: unit, separator: separator)
    }

    public static func change(_ weight: Weight, unit: WeightUnit, separator: String) -> State {
        State(text: unit.text(weight.grams, separator: separator), day: weight.day, isPickingDay: false, id: weight.id, pet: weight.petID, old: weight, unit: unit, separator: separator)
    }

    // MARK: Running

    public static func handle(_ event: Event, in old: State, context: Context) -> (State, [Effect]) {
        var state = old
        if case .saving(let request, let outcome) = old.work {
            switch event {
            case .stored(request):
                state.work = .idle
                return (state, [.finish(outcome)])
            case .notStored(request):
                state.work = .failed
                return (state, [])
            default: return (old, [])
            }
        }
        state.work = .idle
        switch (event, old.step) {
        case (.type(let text), .form): state.text = old.unit.typed(text, after: old.text, separator: old.separator)
        case (.day(let day), .form), (.picked(let day), .form):
            guard day <= context.today else { return (old, []) }
            state.day = day
            if case .day = event { state.isPickingDay = false }
        case (.openCalendar, .form): state.isPickingDay = true
        case (.save, .form):
            guard let grams = old.grams else { return (old, []) }
            if old.old != nil, !old.isChanged { return (old, [.finish(.unchanged)]) }
            // TailDue does not know a pet's birthday yet, so every pet gets the rule for a grown one.
            if let before = context.records.weight(of: old.pet, before: old.day, except: old.id), Weight.isSurprising(grams, after: before.grams, on: old.day) {
                state.step = .checking(grams: grams, before: before)
                return (state, [])
            }
            return store(grams, state, context)
        case (.delete, .form):
            guard let was = old.old else { return (old, []) }
            return store([.deleteWeight(was.id)], .deleted(was), state, context)
        case (.change, .checking): state.step = .form
        case (.keep, .checking(let grams, _)): return store(grams, state, context)
        default: return (old, [])
        }
        return (state, [])
    }

    private static func store(_ grams: Int, _ state: State, _ context: Context) -> (State, [Effect]) {
        let weight = Weight(id: state.id, petID: state.pet, day: state.day, grams: grams, recorded: state.old?.recorded ?? context.now)
        return store([.saveWeight(weight)], .saved(weight), state, context)
    }

    private static func store(_ changes: [Records.Change], _ outcome: Outcome, _ old: State, _ context: Context) -> (State, [Effect]) {
        var state = old
        let request = context.newID()
        state.work = .saving(request, outcome)
        return (state, [.store(changes, request: request)])
    }
}
