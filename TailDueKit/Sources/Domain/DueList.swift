import Foundation

/// Worked out from today's date every time, never stored, so it cannot go stale.
public enum DueState: Equatable, Sendable {
    case noDate
    case later
    case soon(days: Int)
    case today
    case overdue(days: Int)
    /// The owner entered the day of the visit, and it has not passed.
    case booked(Day, inDays: Int)

    public init(next: Day?, today: Day) {
        guard let next else { self = .noDate; return }
        switch today.days(until: next) {
        case let days where days < 0: self = .overdue(days: -days)
        case 0: self = .today
        case let days where days <= 30: self = .soon(days: days)
        default: self = .later
        }
    }

    public var isUrgent: Bool {
        switch self {
        case .overdue, .today, .soon: true
        case .booked(_, let days): days <= 30
        case .noDate, .later: false
        }
    }
}

public struct DueEntry: Identifiable, Equatable, Sendable {
    public let pet: Pet
    public let item: TrackedItem
    public let next: Day?
    public let state: DueState
    public let plan: VisitPlan?
    /// The day of a visit that has passed without a dose. The owner is asked whether it was given, and until then nothing is assumed.
    public let unanswered: Day?
    public var id: UUID { item.id }
    public var isUrgent: Bool { state.isUrgent || unanswered != nil }

    /// Its day has come or passed, or a visit has passed and nobody has said yet whether it was given.
    public var isLate: Bool {
        switch state {
        case .overdue, .today: true
        case .booked(_, let days): days == 0
        case .noDate, .later, .soon: unanswered != nil
        }
    }

    /// Likely part of a visit that took place now. Something booked for a later day is not.
    public var isExpected: Bool { if item.isLicence { false } else if case .booked(_, let days) = state, days > 0 { false } else { isUrgent } }

    init(pet: Pet, item: TrackedItem, next: Day?, plan: VisitPlan?, today: Day) {
        (self.pet, self.item, self.next, self.plan) = (pet, item, next, plan)
        let booked = plan?.booked
        unanswered = booked.flatMap { $0 < today ? $0 : nil }
        state = booked.flatMap { $0 < today ? nil : .booked($0, inDays: today.days(until: $0)) } ?? DueState(next: next, today: today)
    }

    /// The day that decides its place in the list. A booked visit counts instead of the date it is for.
    var day: Day? { unanswered.map { min($0, next ?? $0) } ?? plan?.booked ?? next }
}

public struct DueList: Equatable, Sendable {
    /// Earliest date first, and on the same day a vaccine before a licence. Items without a date come last but are never left out.
    public let entries: [DueEntry]
    /// Pets without any vaccine or treatment yet, also when they have a city licence.
    public let waiting: [Pet]
    /// Photos that nobody typed anything in from. They belong here, because what is on them gets no reminder.
    public let undated: [UndatedPhotos]

    public init(_ records: Records, today: Day) {
        let here = records.pets.values.filter { $0.archived == nil }
        entries = here.flatMap { pet in
            records.items(of: pet.id).map { item in
                DueEntry(pet: pet, item: item, next: records.nextDue(of: item), plan: records.plan(of: item.id), today: today)
            }
        }.sorted { DueList.order($0) < DueList.order($1) }
        let inOrder = here.sorted { ($0.added, $0.id.uuidString) < ($1.added, $1.id.uuidString) }
        waiting = inOrder.filter { records.treatments(of: $0.id).isEmpty }
        undated = inOrder.map { pet in UndatedPhotos(pet: pet, photos: records.booklet(of: pet.id).filter { records.note(on: $0) == .noDates }) }.filter { !$0.photos.isEmpty }
    }

    private static func order(_ entry: DueEntry) -> (Int, Day, Int, String, String) {
        (entry.day == nil ? 1 : 0, entry.day ?? Day(9999, 1, 1), entry.item.isLicence ? 1 : 0, entry.pet.name, entry.item.id.uuidString)
    }

    /// Every pet that is not archived, once, in the order in which it is their turn. Pets with nothing to wait for come last.
    public var pets: [Pet] {
        (entries.map(\.pet) + waiting).reduce(into: []) { pets, pet in if !pets.contains(where: { $0.id == pet.id }) { pets.append(pet) } }
    }

    /// The pet's nearest item, for its row in the list of pets.
    public func next(for pet: UUID) -> DueEntry? { entries.first { $0.pet.id == pet } }
}
