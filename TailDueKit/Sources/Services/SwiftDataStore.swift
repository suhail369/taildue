import Domain
import Foundation
import SwiftData

/// Keeps the records on this phone.
@ModelActor public actor SwiftDataStore: RecordStore {
    enum Problem: Error { case unreadable(String) }

    public static func open(at url: URL? = nil, inMemory: Bool = false) throws -> SwiftDataStore {
        let schema = Schema(versionedSchema: CurrentSchema.self)
        let place = if let url { ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none) } else { ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none) }
        return SwiftDataStore(modelContainer: try ModelContainer(for: schema, migrationPlan: Migrations.self, configurations: place))
    }

    public func load() throws -> Records {
        let pets = try modelContext.fetch(FetchDescriptor<PetRecord>())
        var items: [TrackedItem] = [], doses: [Dose] = []
        for pet in pets {
            for item in pet.items ?? [] {
                items.append(try item.value(of: pet.id))
                doses += try (item.doses ?? []).map { try $0.value(of: item.id) }
            }
        }
        return Records(pets: try pets.map { try $0.value() }, items: items, doses: doses)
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
        case .savePet(let pet): (try find(pet: pet.id) ?? inserted(PetRecord())).take(pet)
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
        case .deletePet(let id): if let record = try find(pet: id) { modelContext.delete(record) }
        case .deleteItem(let id): if let record = try find(item: id) { modelContext.delete(record) }
        case .deleteDose(let id): if let record = try find(dose: id) { modelContext.delete(record) }
        }
    }

    private func inserted<Record: PersistentModel>(_ record: Record) -> Record {
        modelContext.insert(record)
        return record
    }

    private func find(pet id: UUID) throws -> PetRecord? { try modelContext.fetch(FetchDescriptor<PetRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(item id: UUID) throws -> ItemRecord? { try modelContext.fetch(FetchDescriptor<ItemRecord>(predicate: #Predicate { $0.id == id })).first }
    private func find(dose id: UUID) throws -> DoseRecord? { try modelContext.fetch(FetchDescriptor<DoseRecord>(predicate: #Predicate { $0.id == id })).first }
}

/// A date that cannot be read stops loading instead of being dropped, because a missing due date would look like "nothing due".
private func day(_ text: String?) throws -> Day? {
    guard let text else { return nil }
    guard let day = Day(iso: text) else { throw SwiftDataStore.Problem.unreadable(text) }
    return day
}

extension PetRecord {
    func take(_ pet: Pet) {
        (id, name, kind, tint, photo, archived, added) = (pet.id, pet.name, pet.kind.rawValue, pet.tint.text, pet.photo, pet.archived?.iso, pet.added)
    }

    func value() throws -> Pet {
        Pet(id: id, name: name, kind: Pet.Kind(rawValue: kind) ?? .other, tint: PetTint(text: tint) ?? .slate, photo: photo, archived: try day(archived), added: added)
    }
}

extension ItemRecord {
    func take(_ item: TrackedItem) { (id, kind, name, firstDue) = (item.id, item.kind.rawValue, item.name, item.firstDue?.iso) }

    func value(of pet: UUID) throws -> TrackedItem {
        TrackedItem(id: id, petID: pet, kind: TrackedItem.Kind(rawValue: kind) ?? .vaccine, name: name, firstDue: try day(firstDue))
    }
}

extension DoseRecord {
    func take(_ dose: Dose) { (id, given, nextDue, recorded) = (dose.id, dose.given.iso, dose.nextDue?.iso, dose.recorded) }

    func value(of item: UUID) throws -> Dose {
        guard let given = try day(given) else { throw SwiftDataStore.Problem.unreadable("") }
        return Dose(id: id, itemID: item, given: given, nextDue: try day(nextDue), recorded: recorded)
    }
}
