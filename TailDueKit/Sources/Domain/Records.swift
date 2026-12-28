import Foundation

/// Everything the owner has recorded. Storage keeps the same thing on the phone.
public struct Records: Equatable, Sendable {
    public private(set) var pets: [UUID: Pet] = [:]
    public private(set) var items: [UUID: TrackedItem] = [:]
    public private(set) var doses: [UUID: Dose] = [:]

    public enum Change: Equatable, Sendable {
        case savePet(Pet)
        case deletePet(UUID)
        case saveItem(TrackedItem)
        case deleteItem(UUID)
        case saveDose(Dose)
        case deleteDose(UUID)
    }

    public init() {}

    public init(pets: [Pet], items: [TrackedItem], doses: [Dose]) {
        apply(pets.map(Change.savePet) + items.map(Change.saveItem) + doses.map(Change.saveDose))
    }

    public mutating func apply(_ changes: [Change]) {
        for change in changes { apply(change) }
    }

    private mutating func apply(_ change: Change) {
        switch change {
        case .savePet(let pet): pets[pet.id] = pet
        case .saveItem(let item): if pets[item.petID] != nil { items[item.id] = item }
        case .saveDose(let dose): if items[dose.itemID] != nil { doses[dose.id] = dose }
        case .deleteDose(let id): doses[id] = nil
        case .deleteItem(let id):
            items[id] = nil
            doses = doses.filter { $0.value.itemID != id }
        case .deletePet(let id):
            for item in items.values where item.petID == id { apply(.deleteItem(item.id)) }
            pets[id] = nil
        }
    }

    /// What turns these records into `other`. Deleting comes last, so something that moved is never deleted with its old place.
    public func changes(to other: Records) -> [Change] {
        other.pets.values.filter { pets[$0.id] != $0 }.map(Change.savePet)
            + other.items.values.filter { items[$0.id] != $0 }.map(Change.saveItem)
            + other.doses.values.filter { doses[$0.id] != $0 }.map(Change.saveDose)
            + doses.keys.filter { other.doses[$0] == nil }.map(Change.deleteDose)
            + items.keys.filter { other.items[$0] == nil }.map(Change.deleteItem)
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
}
