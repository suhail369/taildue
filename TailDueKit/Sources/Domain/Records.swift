import Foundation

/// Everything the owner has recorded. Storage keeps the same thing on the phone.
public struct Records: Equatable, Sendable {
    public private(set) var pets: [UUID: Pet] = [:]
    public private(set) var items: [UUID: TrackedItem] = [:]
    public private(set) var doses: [UUID: Dose] = [:]
    public private(set) var booklet: [UUID: BookletPhoto] = [:]
    public private(set) var weights: [UUID: Weight] = [:]
    public private(set) var allergies: [UUID: Allergy] = [:]
    public private(set) var notes: [UUID: PetNote] = [:]
    public private(set) var vets: [UUID: Vet] = [:]
    /// By item. Ask `plan(of:)` whether one still counts.
    public private(set) var plans: [UUID: VisitPlan] = [:]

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
        case saveWeight(Weight)
        case deleteWeight(UUID)
        case saveAllergy(Allergy)
        case deleteAllergy(UUID)
        case saveNote(PetNote)
        case deleteNote(UUID)
        case saveVet(Vet)
        /// Pets lose the link. Doses keep the vet's name.
        case deleteVet(UUID)
        case savePlan(VisitPlan)
        case deletePlan(item: UUID)
    }

    public init() {}

    public init(pets: [Pet], items: [TrackedItem], doses: [Dose], booklet: [BookletPhoto] = [], weights: [Weight] = [], allergies: [Allergy] = [], notes: [PetNote] = [], vets: [Vet] = [], plans: [VisitPlan] = []) {
        apply(vets.map(Change.saveVet) + pets.map(Change.savePet) + booklet.map(Change.savePhoto) + weights.map(Change.saveWeight))
        apply(allergies.map(Change.saveAllergy) + notes.map(Change.saveNote) + items.map(Change.saveItem) + doses.map(Change.saveDose) + plans.map(Change.savePlan))
    }

    public mutating func apply(_ changes: [Change]) {
        for change in changes { apply(change) }
    }

    private mutating func apply(_ change: Change) {
        switch change {
        case .savePet(var pet):
            // A pet never points at a vet that is not there.
            pet.vets.formIntersection(vets.keys)
            if let usual = pet.usualVet, !pet.vets.contains(usual) { pet.usualVet = nil }
            pets[pet.id] = pet
        case .saveItem(let item): if pets[item.petID] != nil { items[item.id] = item }
        case .savePhoto(let photo): if pets[photo.petID] != nil { booklet[photo.id] = photo }
        case .saveWeight(let weight): if pets[weight.petID] != nil { weights[weight.id] = weight }
        case .deleteWeight(let id): weights[id] = nil
        case .saveAllergy(let allergy): if pets[allergy.petID] != nil { allergies[allergy.id] = allergy }
        case .deleteAllergy(let id): allergies[id] = nil
        case .saveNote(let note): if pets[note.petID] != nil { notes[note.id] = note }
        case .deleteNote(let id): notes[id] = nil
        case .saveDose(var dose):
            guard let item = items[dose.itemID] else { return }
            // A dose never points at a photo that is not in its own pet's booklet.
            if let photo = dose.photo, booklet[photo]?.petID != item.petID { dose.photo = nil }
            doses[dose.id] = dose
        case .deleteDose(let id): doses[id] = nil
        case .deleteItem(let id):
            items[id] = nil
            plans[id] = nil
            doses = doses.filter { $0.value.itemID != id }
        case .deletePhoto(let id):
            booklet[id] = nil
            for dose in doses.values where dose.photo == id { doses[dose.id]?.photo = nil }
        case .deletePet(let id):
            for item in items.values where item.petID == id { apply(.deleteItem(item.id)) }
            booklet = booklet.filter { $0.value.petID != id }
            weights = weights.filter { $0.value.petID != id }
            allergies = allergies.filter { $0.value.petID != id }
            notes = notes.filter { $0.value.petID != id }
            pets[id] = nil
        case .saveVet(let vet): vets[vet.id] = vet
        case .deleteVet(let id):
            vets[id] = nil
            for pet in pets.values where pet.vets.contains(id) { apply(.savePet(pet)) }
        case .savePlan(let plan): if items[plan.itemID] != nil { plans[plan.itemID] = plan }
        case .deletePlan(let item): plans[item] = nil
        }
    }

    /// What turns these records into `other`. Deleting comes last, so something that moved is never deleted with its old place.
    public func changes(to other: Records) -> [Change] {
        other.vets.values.filter { vets[$0.id] != $0 }.map(Change.saveVet)
            + other.pets.values.filter { pets[$0.id] != $0 }.map(Change.savePet)
            + other.booklet.values.filter { booklet[$0.id] != $0 }.map(Change.savePhoto)
            + other.weights.values.filter { weights[$0.id] != $0 }.map(Change.saveWeight)
            + other.allergies.values.filter { allergies[$0.id] != $0 }.map(Change.saveAllergy)
            + other.notes.values.filter { notes[$0.id] != $0 }.map(Change.saveNote)
            + other.items.values.filter { items[$0.id] != $0 }.map(Change.saveItem)
            + other.doses.values.filter { doses[$0.id] != $0 }.map(Change.saveDose)
            + other.plans.values.filter { plans[$0.itemID] != $0 }.map(Change.savePlan)
            + plans.keys.filter { other.plans[$0] == nil }.map(Change.deletePlan)
            + doses.keys.filter { other.doses[$0] == nil }.map(Change.deleteDose)
            + items.keys.filter { other.items[$0] == nil }.map(Change.deleteItem)
            + weights.keys.filter { other.weights[$0] == nil }.map(Change.deleteWeight)
            + allergies.keys.filter { other.allergies[$0] == nil }.map(Change.deleteAllergy)
            + notes.keys.filter { other.notes[$0] == nil }.map(Change.deleteNote)
            + booklet.keys.filter { other.booklet[$0] == nil }.map(Change.deletePhoto)
            + pets.keys.filter { other.pets[$0] == nil }.map(Change.deletePet)
            + vets.keys.filter { other.vets[$0] == nil }.map(Change.deleteVet)
    }

    /// What takes `changes` back.
    public func undo(of changes: [Change]) -> [Change] {
        var after = self
        after.apply(changes)
        return after.changes(to: self)
    }

    // MARK: Reading

    public func items(of pet: UUID) -> [TrackedItem] {
        items.values.filter { $0.petID == pet }.sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
    }

    /// What a vet gives. The city licence is not one of them.
    public func treatments(of pet: UUID) -> [TrackedItem] { items(of: pet).filter { !$0.isLicence } }

    public func licence(of pet: UUID) -> TrackedItem? { items(of: pet).first(where: \.isLicence) }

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
        let all = doses(from: photo.id), doses = all.filter { items[$0.itemID]?.isLicence == false }.count
        if doses == 0 && !all.isEmpty { return .licence }
        return photo.isDone ? .done : doses == 0 ? .noDates : .doses(doses)
    }
}
