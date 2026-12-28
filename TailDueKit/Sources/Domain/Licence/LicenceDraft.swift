import Foundation

/// A pet's city licence while it is typed in: the day it runs out, and a photo if the owner wants one.
///
/// The app knows no city's rules. It never proposes a day and never says that a pet needs a licence.
public struct LicenceDraft: Fillable {
    public enum Purpose: Equatable, Sendable { case add, renew, change }

    public let purpose: Purpose
    public let petID: UUID
    public var ends: Day?
    public var photo: PhotoDraft
    /// The day the licence before this one runs out. The new one runs longer.
    public let before: Day?

    private let item: TrackedItem
    private let paper: Dose
    private let now: Date
    /// The photo that shows only this licence. It goes when the licence goes, or it would stand among the booklet photos without a date.
    private let ownPhoto: UUID?
    /// An older licence stays when this one is deleted.
    private let isOnlyOne: Bool

    /// The first licence of a pet, or a renewed one after the one it has.
    public static func new(for pet: UUID, records: Records, today: Day, now: Date, newID: () -> UUID) -> LicenceDraft {
        let old = records.licence(of: pet), item = old ?? TrackedItem(id: newID(), petID: pet, kind: .licence, name: ""), last = records.doses(of: item.id).first
        // Always after the last one, also when the phone's date was wrong when that was typed in, because only the newest one counts.
        let paper = Dose(id: newID(), itemID: item.id, given: max(today, last?.given ?? today), nextDue: nil, recorded: max(now, last?.recorded.addingTimeInterval(1) ?? now))
        return LicenceDraft(old == nil ? .add : .renew, item, paper, before: old.flatMap(records.nextDue), records, now)
    }

    /// Nil when there is nothing to change any more.
    public static func change(_ item: TrackedItem, records: Records, now: Date) -> LicenceDraft? {
        let papers = records.doses(of: item.id)
        return papers.first.map { LicenceDraft(.change, item, $0, before: papers.dropFirst().first?.nextDue, records, now) }
    }

    private init(_ purpose: Purpose, _ item: TrackedItem, _ paper: Dose, before: Day?, _ records: Records, _ now: Date) {
        (self.purpose, petID, self.item, self.paper, self.before, self.now) = (purpose, item.petID, item, paper, before, now)
        (ends, photo) = (paper.nextDue, PhotoDraft(paper.photo))
        ownPhoto = paper.photo.flatMap { records.doses(from: $0).count == 1 ? $0 : nil }
        isOnlyOne = records.doses(of: item.id).allSatisfy { $0.id == paper.id }
    }

    /// The first day that can be chosen.
    public var earliest: Day? { before?.adding(days: 1) }

    /// It can be saved, but the owner is told first what that leads to.
    public func hasRunOut(today: Day) -> Bool { ends.map { $0 < today } ?? false }

    public var tidy: LicenceDraft { self }

    public var isComplete: Bool {
        guard let ends else { return false }
        return !photo.isAdding && earliest.map { ends >= $0 } ?? true
    }

    public var save: [Records.Change] {
        var paper = paper, changes: [Records.Change] = []
        (paper.nextDue, paper.photo) = (ends, photo.photo)
        if purpose == .add { changes.append(.saveItem(item)) }
        if let new = photo.photo, new != self.paper.photo { changes.append(.savePhoto(BookletPhoto(id: new, petID: petID, added: now))) }
        changes.append(.saveDose(paper))
        if let ownPhoto, ownPhoto != photo.photo { changes.append(.deletePhoto(ownPhoto)) }
        return changes
    }

    public var delete: [Records.Change]? {
        [isOnlyOne ? .deleteItem(item.id) : .deleteDose(paper.id)] + (ownPhoto.map { [.deletePhoto($0)] } ?? [])
    }
}
