import Foundation

/// Everything the owner has recorded. Storage keeps the same thing on the phone.
public struct Records: Equatable, Sendable {
    public private(set) var pets: [UUID: Pet] = [:]
    public private(set) var items: [UUID: TrackedItem] = [:]
    public private(set) var doses: [UUID: Dose] = [:]
    public private(set) var booklet: [UUID: BookletPhoto] = [:]

    public enum Change: Equatable, Sendable {
        case savePet(Pet)
        case deletePet(UUID)
        case saveItem(TrackedItem)
        case deleteItem(UUID)
        case saveDose(Dose)
        case deleteDose(UUID)
        case savePhoto(BookletPhoto)
        /// Doses that point at it stay, without a photo.
        case deletePhoto(UUID)
    }

    public init() {}

    public init(pets: [Pet], items: [TrackedItem], doses: [Dose], booklet: [BookletPhoto] = []) {
        apply(pets.map(Change.savePet) + booklet.map(Change.savePhoto) + items.map(Change.saveItem) + doses.map(Change.saveDose))
    }

    public mutating func apply(_ changes: [Change]) {
        for change in changes { apply(change) }
    }

    private mutating func apply(_ change: Change) {
        switch change {
        case .savePet(let pet): pets[pet.id] = pet
        case .saveItem(let item): if pets[item.petID] != nil { items[item.id] = item }
        case .savePhoto(let photo): if pets[photo.petID] != nil { booklet[photo.id] = photo }
        case .saveDose(var dose):
            guard let item = items[dose.itemID] else { return }
            // A dose never points at a photo that is not in its own pet's booklet.
            if let photo = dose.photo, booklet[photo]?.petID != item.petID { dose.photo = nil }
            doses[dose.id] = dose
        case .deleteDose(let id): doses[id] = nil
        case .deleteItem(let id):
            items[id] = nil
            doses = doses.filter { $0.value.itemID != id }
        case .deletePhoto(let id):
            booklet[id] = nil
            for dose in doses.values where dose.photo == id { doses[dose.id]?.photo = nil }
        case .deletePet(let id):
            for item in items.values where item.petID == id { apply(.deleteItem(item.id)) }
            booklet = booklet.filter { $0.value.petID != id }
            pets[id] = nil
        }
    }

    /// What turns these records into `other`. Deleting comes last, so something that moved is never deleted with its old place.
    public func changes(to other: Records) -> [Change] {
        other.pets.values.filter { pets[$0.id] != $0 }.map(Change.savePet)
            + other.booklet.values.filter { booklet[$0.id] != $0 }.map(Change.savePhoto)
            + other.items.values.filter { items[$0.id] != $0 }.map(Change.saveItem)
            + other.doses.values.filter { doses[$0.id] != $0 }.map(Change.saveDose)
            + doses.keys.filter { other.doses[$0] == nil }.map(Change.deleteDose)
            + items.keys.filter { other.items[$0] == nil }.map(Change.deleteItem)
            + booklet.keys.filter { other.booklet[$0] == nil }.map(Change.deletePhoto)
            + pets.keys.filter { other.pets[$0] == nil }.map(Change.deletePet)
    }

    // MARK: Reading

    public func items(of pet: UUID) -> [TrackedItem] {
        items.values.filter { $0.petID == pet }.sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
    }

    /// Newest first. Two doses on one day keep the order they were recorded in.
    public func doses(of item: UUID) -> [Dose] {
        doses.values.filter { $0.itemID == item }
            .sorted { ($0.given, $0.recorded, $0.id.uuidString) > ($1.given, $1.recorded, $1.id.uuidString) }
    }

    /// Only the newest dose sets the next date, so old booklet pages can be typed in afterwards in any order.
    public func nextDue(of item: TrackedItem) -> Day? {
        let doses = doses(of: item.id)
        return doses.isEmpty ? item.firstDue : doses[0].nextDue
    }

    /// In the order in which they were added.
    public func booklet(of pet: UUID) -> [BookletPhoto] {
        booklet.values.filter { $0.petID == pet }.sorted { ($0.added, $0.id.uuidString) < ($1.added, $1.id.uuidString) }
    }

    /// Newest first.
    public func doses(from photo: UUID) -> [Dose] {
        doses.values.filter { $0.photo == photo }.sorted { ($0.given, $0.id.uuidString) > ($1.given, $1.id.uuidString) }
    }

    public func note(on photo: BookletPhoto) -> BookletPhoto.Note {
        let doses = doses(from: photo.id).count
        return photo.isDone ? .done : doses == 0 ? .noDates : .doses(doses)
    }
}
