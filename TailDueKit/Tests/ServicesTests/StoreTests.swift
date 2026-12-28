import Domain
import Foundation
@testable import Services
import SwiftData
import Testing

struct StoreTests {
    let today = Day(2026, 12, 28)

    func newFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// Whatever is added, changed or deleted, the phone holds exactly what the app shows, also after it is closed and opened.
    @Test(arguments: 0..<12) func storageMatchesTheApp(seed: Int) async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        var store = try SwiftDataStore.open(at: file), records = Records()
        var random = Seeded(seed)
        for step in 0..<40 {
            let changes = changes(to: records, step: step, using: &random)
            records.apply(changes)
            try await store.save(changes)
            if step % 13 == 0 { store = try SwiftDataStore.open(at: file) }
        }
        #expect(try await store.load() == records, "seed \(seed)")
        #expect(try await SwiftDataStore.open(at: file).load() == records, "seed \(seed)")
    }

    /// A restore puts other records in place of all that is there, also when some of them are the same.
    @Test(arguments: 0..<12) func storageTakesOverOtherRecords(seed: Int) async throws {
        let store = try SwiftDataStore.open(inMemory: true)
        var random = Seeded(seed), records = Records(), earlier = Records()
        for step in 0..<40 {
            let changes = changes(to: records, step: step, using: &random)
            records.apply(changes)
            try await store.save(changes)
            if step == seed * 2 { earlier = records }
        }
        try await store.save(records.changes(to: earlier))
        #expect(try await store.load() == earlier, "seed \(seed)")
        try await store.save(earlier.changes(to: records))
        #expect(try await store.load() == records, "seed \(seed)")
    }

    func changes(to records: Records, step: Int, using random: inout Seeded) -> [Records.Change] {
        let pet = pick(records.pets, using: &random), item = pick(records.items, using: &random), dose = pick(records.doses, using: &random), photo = pick(records.booklet, using: &random)
        switch Int.random(in: 0..<13, using: &random) {
        case 0, 1, 2:
            if let item { return [.saveDose(Dose(id: random.id(), itemID: item.id, given: today.adding(days: -step), nextDue: step.isMultiple(of: 3) ? nil : today, recorded: Date(timeIntervalSince1970: Double(step)), photo: photo?.id))] }
        case 3, 4: if let pet { return [.saveItem(TrackedItem(id: random.id(), petID: pet.id, kind: .vaccine, name: "Rabies \(step)", firstDue: today))] }
        case 5: if var pet { pet.name = "छोटू \(step)"; pet.archived = today; pet.photo = random.id(); pet.tint = .own(OwnColor(red: 30, green: 144, blue: UInt8(step))); return [.savePet(pet)] }
        case 6: if let dose { return [.deleteDose(dose.id)] }
        case 7: if let item, step.isMultiple(of: 2) { return [.deleteItem(item.id)] }
        case 8, 9: if let pet { return [.savePhoto(BookletPhoto(id: random.id(), petID: pet.id, added: Date(timeIntervalSince1970: Double(step))))] }
        case 10: if var photo { photo.isDone.toggle(); return [.savePhoto(photo)] }
        case 11: if let photo { return [.deletePhoto(photo.id)] }
        default: if let pet, step.isMultiple(of: 5) { return [.deletePet(pet.id)] }
        }
        return [.savePet(Pet(id: random.id(), name: "Pet \(step)", kind: .cat, tint: .sand, added: Date(timeIntervalSince1970: Double(step))))]
    }

    /// A dictionary has no fixed order, and the same seed must do the same thing twice.
    func pick<Value>(_ all: [UUID: Value], using random: inout Seeded) -> Value? {
        all.sorted { $0.key.uuidString < $1.key.uuidString }.randomElement(using: &random)?.value
    }

    /// An owner who updates the app keeps everything the first version stored.
    @Test func recordsOfTheFirstVersionSurviveTheUpdate() async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        let pet = UUID(), item = UUID(), dose = UUID()
        do {
            let schema = Schema(versionedSchema: SchemaV1.self)
            let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: file, cloudKitDatabase: .none)))
            let loki = SchemaV1.PetRecord(), deworming = SchemaV1.ItemRecord(), given = SchemaV1.DoseRecord()
            (loki.id, loki.name, loki.kind, loki.tint) = (pet, "Loki", "cat", "sand")
            (deworming.id, deworming.kind) = (item, "deworming")
            (given.id, given.given, given.nextDue) = (dose, "2026-12-09", "2027-01-09")
            context.insert(loki)
            context.insert(deworming)
            context.insert(given)
            deworming.pet = loki
            given.item = deworming
            try context.save()
        }
        let records = try await SwiftDataStore.open(at: file).load()
        #expect(records.pets[pet] == Pet(id: pet, name: "Loki", kind: .cat, tint: .sand, added: .distantPast))
        #expect(records.items[item]?.petID == pet && records.doses[dose]?.nextDue == Day(2027, 1, 9))
    }

    @Test func recordsOfTheSecondVersionSurviveTheUpdate() async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        let pet = UUID(), face = UUID(), item = UUID(), dose = UUID(), page = UUID()
        do {
            let schema = Schema(versionedSchema: SchemaV2.self)
            let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: file, cloudKitDatabase: .none)))
            let loki = SchemaV2.PetRecord(), deworming = SchemaV2.ItemRecord(), given = SchemaV2.DoseRecord()
            (loki.id, loki.name, loki.kind, loki.tint, loki.photo) = (pet, "Loki", "cat", "#1E90FF", face)
            (deworming.id, deworming.kind) = (item, "deworming")
            (given.id, given.given, given.nextDue) = (dose, "2026-12-09", "2027-01-09")
            context.insert(loki)
            context.insert(deworming)
            context.insert(given)
            deworming.pet = loki
            given.item = deworming
            try context.save()
        }
        let store = try SwiftDataStore.open(at: file)
        var records = try await store.load()
        #expect(records.pets[pet]?.photo == face && records.doses[dose]?.nextDue == Day(2027, 1, 9) && records.booklet.isEmpty)

        // What is new works on the old records.
        var changed = try #require(records.doses[dose])
        changed.photo = page
        let changes = [Records.Change.savePhoto(BookletPhoto(id: page, petID: pet, added: .distantPast)), .saveDose(changed)]
        records.apply(changes)
        try await store.save(changes)
        #expect(try await SwiftDataStore.open(at: file).load() == records && records.doses[dose]?.photo == page)
    }

    @Test func aDateThatCannotBeReadIsNeverSilentlyDropped() async throws {
        let store = try SwiftDataStore.open(inMemory: true)
        let pet = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
        try await store.save([.savePet(pet)])
        try await store.damageArchivedDate()
        await #expect(throws: SwiftDataStore.Problem.self) { try await store.load() }
    }

    @Test func draftsSurviveAndADamagedFileIsIgnored() throws {
        let folder = try newFolder(), drafts = FileDraftStore(folder: folder), pet = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(drafts.load().isEmpty)
        drafts.save([pet.id: AddMachine.newSticker(for: pet)])
        #expect(drafts.load()[pet.id]?.name == "Bruno")
        try Data("oops".utf8).write(to: folder.appending(path: "drafts.json"))
        #expect(drafts.load().isEmpty)
    }
}

extension SwiftDataStore {
    func damageArchivedDate() throws {
        for pet in try modelContext.fetch(FetchDescriptor<PetRecord>()) { pet.archived = "2027-02-31" }
        try modelContext.save()
    }
}
