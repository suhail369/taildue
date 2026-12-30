import Foundation

/// Cuts one sticker out of a booklet photo and keeps it as a photo of its own. The page stays as it is.
///
///     closed ──▶ opening ──▶ cutting ──▶ keeping ──▶ storing ──▶ closed
///                               ▲───────────┴───────────┘ it did not work, and nothing the owner did is lost
public struct StickerMachine: Equatable, Sendable {
    public enum Work: Equatable, Sendable { case closed, opening(UUID), cutting, keeping(UUID), storing(UUID) }

    public enum Event: Equatable, Sendable {
        /// The dose is the one from which the page was opened, if any.
        case asked(page: UUID, dose: UUID?)
        case opened(request: UUID), notOpened(request: UUID)
        case chose(dose: UUID?)
        case cut, closed
        case kept(UUID), notKept(UUID)
        case stored(UUID), notStored(UUID)
    }

    public enum Effect: Equatable, Sendable {
        case open(page: UUID, request: UUID)
        case keep(as: UUID)
        case store([Records.Change], sticker: UUID)
        /// The file is there, but the booklet does not know it.
        case remove(UUID)
        case show(UUID)
    }

    public private(set) var work = Work.closed
    public private(set) var page: UUID?
    /// Whose sticker it is. Nil when nothing was typed in from it yet.
    public private(set) var dose: UUID?
    public private(set) var hasFailed = false

    public init() {}

    public var isOpen: Bool { switch work { case .closed, .opening: false; case .cutting, .keeping, .storing: true } }
    public var isBusy: Bool { switch work { case .closed, .cutting: false; case .opening, .keeping, .storing: true } }

    public mutating func handle(_ event: Event, in records: Records, clock: AppClock) -> [Effect] {
        switch (event, work) {
        case (.asked(let page, let dose), .closed):
            let request = clock.newID()
            (self.page, self.dose, hasFailed, work) = (page, nil, false, .opening(request))
            choose(dose, in: records)
            return [.open(page: page, request: request)]
        case (.opened(let request), .opening(let wanted)) where request == wanted: work = .cutting
        case (.notOpened(let request), .opening(let wanted)) where request == wanted: (work, hasFailed) = (.closed, true)
        case (.chose(let dose), .cutting): choose(dose, in: records)
        case (.cut, .cutting):
            let sticker = clock.newID()
            (work, hasFailed) = (.keeping(sticker), false)
            return [.keep(as: sticker)]
        // Once it is being stored it can no longer be stopped halfway.
        case (.closed, .opening), (.closed, .cutting), (.closed, .keeping): (work, hasFailed) = (.closed, false)
        case (.kept(let id), .keeping(let wanted)) where id == wanted:
            guard let page = page.flatMap({ records.booklet[$0] }) else {
                work = .closed
                return [.remove(id)]
            }
            work = .storing(id)
            return [.store(records.keeping(BookletPhoto(id: id, petID: page.petID, added: clock.now()), cutFrom: page, of: dose), sticker: id)]
        // The owner closed the page before the file was written.
        case (.kept(let id), _): return work == .storing(id) ? [] : [.remove(id)]
        case (.notKept(let id), .keeping(let wanted)) where id == wanted: (work, hasFailed) = (.cutting, true)
        case (.stored(let id), .storing(let wanted)) where id == wanted:
            work = .closed
            return [.show(id)]
        case (.notStored(let id), .storing(let wanted)) where id == wanted:
            (work, hasFailed) = (.cutting, true)
            return [.remove(id)]
        default: break
        }
        return []
    }

    private mutating func choose(_ dose: UUID?, in records: Records) {
        guard let dose else { return self.dose = nil }
        if let page, records.stickerDoses(on: page).contains(where: { $0.id == dose }) { self.dose = dose }
    }
}

extension Records {
    /// Whose sticker can be on this page: first the doses that were typed in from it, then those of the same pet without a photo. Newest first.
    /// A licence is a paper of its own and has no sticker.
    public func stickerDoses(on page: UUID) -> [Dose] {
        guard let pet = booklet[page]?.petID else { return [] }
        let mine = doses.values.filter { dose in items[dose.itemID].map { $0.petID == pet && !$0.isLicence } ?? false }
        func newest(_ photo: UUID?) -> [Dose] { mine.filter { $0.photo == photo }.sorted { ($0.given, $0.id.uuidString) > ($1.given, $1.id.uuidString) } }
        return newest(page) + newest(nil)
    }

    /// The dose now points at its own sticker instead of the whole page.
    /// A page without a typed-in dose asks the owner for its dates. From here on the sticker asks for them, so the page stops.
    func keeping(_ sticker: BookletPhoto, cutFrom page: BookletPhoto, of dose: UUID?) -> [Change] {
        var changes = [Change.savePhoto(sticker)], left = doses(from: page.id).count
        if var dose = dose.flatMap({ doses[$0] }) {
            if dose.photo == page.id { left -= 1 }
            dose.photo = sticker.id
            changes.append(.saveDose(dose))
        }
        if left == 0, !page.isDone {
            var done = page
            done.isDone = true
            changes.append(.savePhoto(done))
        }
        return changes
    }
}
