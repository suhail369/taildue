import Foundation

/// Worked out from today's date every time, never stored, so it cannot go stale.
public enum DueState: Equatable, Sendable {
    case noDate
    case later
    case soon(days: Int)
    case today
    case overdue(days: Int)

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
        case .noDate, .later: false
        }
    }
}

public struct DueEntry: Identifiable, Equatable, Sendable {
    public let pet: Pet
    public let item: TrackedItem
    public let next: Day?
    public let state: DueState
    public var id: UUID { item.id }
}

public struct DueList: Equatable, Sendable {
    /// Earliest date first. Items without a date come last but are never left out.
    public let entries: [DueEntry]
    /// Pets with nothing recorded yet.
    public let waiting: [Pet]
    /// Photos that nobody typed anything in from. They belong here, because what is on them gets no reminder.
    public let undated: [UndatedPhotos]

    public init(_ records: Records, today: Day) {
        let here = records.pets.values.filter { $0.archived == nil }
        entries = here.flatMap { pet in
            records.items(of: pet.id).map { item in
                let next = records.nextDue(of: item)
                return DueEntry(pet: pet, item: item, next: next, state: DueState(next: next, today: today))
            }
        }.sorted { DueList.order($0) < DueList.order($1) }
        let inOrder = here.sorted { ($0.added, $0.id.uuidString) < ($1.added, $1.id.uuidString) }
        waiting = inOrder.filter { records.items(of: $0.id).isEmpty }
        undated = inOrder.map { pet in UndatedPhotos(pet: pet, photos: records.booklet(of: pet.id).filter { records.note(on: $0) == .noDates }) }.filter { !$0.photos.isEmpty }
    }

    private static func order(_ entry: DueEntry) -> (Int, Day, String, String) {
        (entry.next == nil ? 1 : 0, entry.next ?? Day(9999, 1, 1), entry.pet.name, entry.item.id.uuidString)
    }

    /// The pet's nearest item, for its row in the list of pets.
    public func next(for pet: UUID) -> DueEntry? { entries.first { $0.pet.id == pet } }
}
