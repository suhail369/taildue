import Foundation

/// From something due to a booked visit, and afterwards to "Was it given?".
///
///     overview ──▶ asking ──▶ day ──▶ closed     ("Call to book", then "Did you book it?")
///     choosing ──▶ day ──▶ closed                ("Booked for…" on a reminder about several things)
///     choosing ──▶ closed, recording             ("Record as given" on such a reminder)
///
/// Nothing is assumed: not that a call worked, and not that a visit took place.
public enum BookingMachine {
    public enum Goal: Equatable, Sendable { case book, record }
    public enum Step: Equatable, Sendable { case overview, asking, choosing(Goal), day }
    public enum Call: Equatable, Sendable { case none, asked(UUID), started, notPossible }
    /// Said after the sheet is closed.
    public enum News: Equatable, Sendable { case booked(Day), tomorrow }
    public enum Work: Equatable, Sendable { case idle, saving(UUID, News?), failed }

    public struct State: Equatable, Sendable {
        /// What this is about, in the order of the due list.
        public let items: [UUID]
        public internal(set) var step: Step
        let start: Step
        /// What the next answer is for.
        public internal(set) var chosen: Set<UUID>
        public internal(set) var day: Day?
        public internal(set) var call = Call.none
        public internal(set) var work = Work.idle

        public var canGoBack: Bool { step != start }
    }

    public enum Event: Equatable, Sendable {
        case call(UUID), callAnswered(UUID, isPossible: Bool)
        /// The answers to "Did you book it?".
        case booked, noAnswer, notYet
        /// The visit was booked in another way, or the day changes.
        case pickDay(UUID)
        case tick(UUID), go
        case day(Day), save
        /// The day passed and nothing was given, or the visit is off.
        case notBooked(UUID)
        case record(UUID)
        case back
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        case dial(item: UUID, request: UUID)
        case store([Records.Change], request: UUID)
        case record([UUID])
        case tell(News)
        case close
    }

    public struct Context: Sendable {
        let today: Day, records: Records, newID: @Sendable () -> UUID
        public init(clock: AppClock, records: Records) { (today, self.records, newID) = (clock.today, records, clock.newID) }
    }

    // MARK: Starting

    public static func overview(of items: [UUID]) -> State { State(items: items, step: .overview, start: .overview, chosen: []) }

    /// With several things on one reminder nothing is ticked, because the owner may have done only one of them.
    /// `ticked` is the one the owner has just tapped, if any.
    public static func reply(_ goal: Goal, about items: [UUID], ticked: UUID? = nil) -> State {
        let step = items.count == 1 && goal == .book ? Step.day : .choosing(goal)
        return State(items: items, step: step, start: step, chosen: items.count == 1 ? Set(items) : ticked.map { [$0] } ?? [])
    }

    // MARK: Running

    public static func handle(_ event: Event, in old: State, context: Context) -> (State, [Effect]) {
        var state = old
        if case .saving(let request, let news) = old.work {
            switch event {
            case .stored(request):
                state.work = .idle
                if let news { return (state, [.tell(news), .close]) }
                return (state, [])
            case .notStored(request):
                state.work = .failed
                return (state, [])
            default: return (old, [])
            }
        }
        state.work = .idle
        switch event {
        case .stored, .notStored: return (old, [])
        case .call(let item):
            let request = context.newID()
            (state.step, state.chosen, state.call) = (.asking, [item], .asked(request))
            return (state, [.dial(item: item, request: request)])
        case .callAnswered(let request, let isPossible):
            guard old.call == .asked(request) else { return (old, []) }
            state.call = isPossible ? .started : .notPossible
        case .booked:
            guard old.step == .asking else { return (old, []) }
            state.step = .day
        case .noAnswer:
            guard old.step == .asking else { return (old, []) }
            let tomorrow = context.today.adding(days: 1)
            return store(old.items.filter(old.chosen.contains).map { context.records.reminding($0, on: tomorrow) }, .tomorrow, state, context)
        case .notYet: return (old, [.close])
        case .pickDay(let item): (state.step, state.chosen, state.day) = (.day, [item], context.records.plan(of: item)?.booked.flatMap { $0 < context.today ? nil : $0 })
        case .tick(let item): state.chosen.formSymmetricDifference([item])
        case .go:
            guard case .choosing(let goal) = old.step, !old.chosen.isEmpty else { return (old, []) }
            if goal == .record { return (old, [.record(old.items.filter(old.chosen.contains))]) }
            state.step = .day
        case .day(let day): state.day = day
        case .save:
            guard old.step == .day, let day = old.day, day >= context.today else { return (old, []) }
            return store(old.items.filter(old.chosen.contains).map { context.records.booking($0, on: day) }, .booked(day), state, context)
        case .notBooked(let item): return store([context.records.booking(item, on: nil)], nil, state, context)
        case .record(let item): return (old, [.record([item])])
        case .back:
            guard old.canGoBack else { return (old, [.close]) }
            (state.step, state.day, state.call) = (old.start, nil, .none)
        }
        return (state, [])
    }

    private static func store(_ changes: [Records.Change], _ news: News?, _ old: State, _ context: Context) -> (State, [Effect]) {
        guard !changes.isEmpty else { return (old, [.close]) }
        var state = old
        let request = context.newID()
        state.work = .saving(request, news)
        return (state, [.store(changes, request: request)])
    }
}
