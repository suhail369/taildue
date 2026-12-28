import Foundation

/// Adds chosen pictures to a pet's booklet, one after another. A big picture, or one that is still in iCloud, takes a moment.
///
///     idle ──▶ keeping ──▶ storing ──▶ keeping the next one … ──▶ idle
///
/// One that fails is counted and the others go on. Every picture has its own ID, which also tells a late answer apart.
public struct BookletImport: Equatable, Sendable {
    public enum Work: Equatable, Sendable { case idle, keeping(UUID), storing(UUID) }

    public enum Event: Equatable, Sendable {
        case chosen(Int)
        case kept(UUID), notKept(UUID)
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        /// Make a smaller copy of the picture at this place among the chosen ones.
        case keep(Int, as: UUID)
        case store(BookletPhoto)
        /// The file is there, but the booklet does not know it.
        case remove(UUID)
        case finish([UUID])
    }

    public private(set) var work = Work.idle
    public private(set) var chosen = 0
    public private(set) var added: [UUID] = []
    public private(set) var failed = 0
    private var newest = Date.distantPast

    public init() {}

    public var isAdding: Bool { work != .idle }
    /// Which one it is busy with, starting at 1.
    public var current: Int { added.count + failed + 1 }

    public mutating func handle(_ event: Event, for pet: UUID, clock: AppClock) -> [Effect] {
        switch (event, work) {
        case (.chosen(let count), .idle):
            guard count > 0 else { return [] }
            (chosen, added, failed) = (count, [], 0)
            return next(clock)
        // More pictures while the first ones are still being added.
        case (.chosen(let count), _): chosen += max(0, count)
        case (.kept(let id), .keeping(let wanted)) where id == wanted:
            work = .storing(id)
            // Later than the one before, so the pages stay in the order in which they were chosen.
            newest = max(clock.now(), newest.addingTimeInterval(0.001))
            return [.store(BookletPhoto(id: id, petID: pet, added: newest))]
        case (.notKept(let id), .keeping(let wanted)) where id == wanted:
            failed += 1
            return next(clock)
        case (.stored(let id), .storing(let wanted)) where id == wanted:
            added.append(id)
            return next(clock)
        case (.notStored(let id), .storing(let wanted)) where id == wanted:
            failed += 1
            return [.remove(id)] + next(clock)
        default: break
        }
        return []
    }

    private mutating func next(_ clock: AppClock) -> [Effect] {
        guard current <= chosen else {
            work = .idle
            return [.finish(added)]
        }
        let id = clock.newID()
        work = .keeping(id)
        return [.keep(current - 1, as: id)]
    }
}
