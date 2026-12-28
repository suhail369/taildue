import Domain
import Foundation
import SwiftData

/// Keeps the records on this phone.
///
/// Not a `@ModelActor`. On iOS 27 its work runs on the thread that asks for it, which here is the main one, so a slow save held up the screen.
public actor SwiftDataStore: RecordStore {
    enum Problem: Error { case unreadable(String) }

    let modelContext: ModelContext

    private init(_ container: ModelContainer) { modelContext = ModelContext(container) }

    /// Not on the main thread either, because opening can mean moving every record to a newer version.
    @concurrent public static func open(at url: URL? = nil, inMemory: Bool = false) async throws -> SwiftDataStore {
        let schema = Schema(versionedSchema: CurrentSchema.self)
        let place = if let url { ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none) } else { ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none) }
        return SwiftDataStore(try ModelContainer(for: schema, migrationPlan: Migrations.self, configurations: place))
    }

    public func load() throws -> Records {
        let pets = try modelContext.fetch(FetchDescriptor<PetRecord>())
        var items: [TrackedItem] = [], doses: [Dose] = [], booklet: [BookletPhoto] = [], weights: [Weight] = [], allergies: [Allergy] = [], notes: [PetNote] = [], plans: [VisitPlan] = []
        for pet in pets {
            booklet += (pet.booklet ?? []).map { $0.value(of: pet.id) }
            weights += try (pet.weights ?? []).map { try $0.value(of: pet.id) }
            allergies += (pet.allergies ?? []).map { $0.value(of: pet.id) }
            notes += try (pet.notes ?? []).map { try $0.value(of: pet.id) }
            for item in pet.items ?? [] {
                items.append(try item.value(of: pet.id))
                if let plan = item.plan { plans.append(try plan.value(of: item.id)) }
                doses += try (item.doses ?? []).map { try $0.value(of: item.id) }
            }
        }
        let vets = try modelContext.fetch(FetchDescriptor<VetRecord>()).map { try $0.value() }
        return Records(pets: try pets.map { try $0.value() }, items: items, doses: doses, booklet: booklet, weights: weights, allergies: allergies, notes: notes, vets: vets, plans: plans)
    }

    public func save(_ changes: [Records.Change]) throws {
        do {
            for change in changes { try apply(change) }
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    private func apply(_ change: Records.Change) throws {
        switch change {
        case .savePet(let pet):
            let record = try find(pet: pet.id) ?? inserted(PetRecord())
            record.take(pet)
            // The same rule as in `Records`: a pet never points at a vet that is not there.
            let ids = Array(pet.vets), vets = ids.isEmpty ? [] : try modelContext.fetch(FetchDescriptor<VetRecord>(predicate: #Predicate { ids.contains($0.id) }))
            record.vets = vets
            if !vets.contains(where: { $0.id == pet.usualVet }) { record.usualVet = nil }
        case .saveItem(let item):
            guard let owner = try find(pet: item.petID) else { return }
            let record = try find(item: item.id) ?? inserted(ItemRecord())
            record.take(item)
            record.pet = owner
        case .saveDose(let dose):
            guard let owner = try find(item: dose.itemID) else { return }
            let record = try find(dose: dose.id) ?? inserted(DoseRecord())
            record.take(dose)
            record.item = owner
            // The same rule as in `Records`: a dose never points at a photo of another pet.
            if let photo = dose.photo, try find(photo: photo)?.pet?.id != owner.pet?.id { record.photo = nil }
        case .savePhoto(let photo):
            guard let owner = try find(pet: photo.petID) else { return }
            let record = try find(photo: photo.id) ?? inserted(PhotoRecord())
            record.take(photo)
            record.pet = owner
        case .saveWeight(let weight):
            guard let owner = try find(pet: weight.petID) else { return }
            let record = try find(weight: weight.id) ?? inserted(WeightRecord())
            record.take(weight)
            record.pet = owner
        case .deleteWeight(let id): if let record = try find(weight: id) { modelContext.delete(record) }
        case .saveAllergy(let allergy):
            guard let owner = try find(pet: allergy.petID) else { return }
            let record = try find(allergy: allergy.id) ?? inserted(AllergyRecord())
            record.take(allergy)
            record.pet = owner
        case .deleteAllergy(let id): if let record = try find(allergy: id) { modelContext.delete(record) }
        case .saveNote(let note):
            guard let owner = try find(pet: note.petID) else { return }
            let record = try find(note: note.id) ?? inserted(NoteRecord())
            record.take(note)
            record.pet = owner
        case .deleteNote(let id): if let record = try find(note: id) { modelContext.delete(record) }
        case .deletePet(let id): if let record = try find(pet: id) { modelContext.delete(record) }
        case .deleteItem(let id): if let record = try find(item: id) { modelContext.delete(record) }
        case .deleteDose(let id): if let record = try find(dose: id) { modelContext.delete(record) }
        case .deletePhoto(let id):
            let photo: UUID? = id
            for dose in try modelContext.fetch(FetchDescriptor<DoseRecord>(predicate: #Predicate { $0.photo == photo })) { dose.photo = nil }
            if let record = try find(photo: id) { modelContext.delete(record) }
        case .saveVet(let vet): try (find(vet: vet.id) ?? inserted(VetRecord())).take(vet)
        case .deleteVet(let id):
            guard let record = try find(vet: id) else { return }
            for pet in record.pets ?? [] where pet.usualVet == id { pet.usualVet = nil }
            modelContext.delete(record)
        case .savePlan(let plan):
            guard let owner = try find(item: plan.itemID) else { return }
            let record = owner.plan ?? inserted(PlanRecord())
            record.take(plan)
            record.item = owner
        case .deletePlan(let item): if let record = try find(item: item)?.plan { modelContext.delete(record) }
        }
    }

    private func inserted<Record: PersistentModel>(_ record: Record) -> Record {
        modelContext.insert(record)
        return record
    }

    private func find(pet id: UUID) throws -> PetRecord? { try modelContext.fetch(FetchDescriptor<PetRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(item id: UUID) throws -> ItemRecord? { try modelContext.fetch(FetchDescriptor<ItemRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(photo id: UUID) throws -> PhotoRecord? { try modelContext.fetch(FetchDescriptor<PhotoRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(weight id: UUID) throws -> WeightRecord? { try modelContext.fetch(FetchDescriptor<WeightRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(allergy id: UUID) throws -> AllergyRecord? { try modelContext.fetch(FetchDescriptor<AllergyRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(note id: UUID) throws -> NoteRecord? { try modelContext.fetch(FetchDescriptor<NoteRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(vet id: UUID) throws -> VetRecord? { try modelContext.fetch(FetchDescriptor<VetRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(dose id: UUID) throws -> DoseRecord? { try modelContext.fetch(FetchDescriptor<DoseRecord>(predicate: #Predicate { $0.id == id })).first }
}
