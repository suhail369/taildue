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
    @Test(arguments: 0..<24) func storageMatchesTheApp(seed: Int) async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        var store = try await SwiftDataStore.open(at: file), records = Records()
        var random = Seeded(seed)
        for step in 0..<40 {
            let changes = changes(to: records, step: step, using: &random)
            records.apply(changes)
            try await store.save(changes)
            if step % 13 == 0 { store = try await SwiftDataStore.open(at: file) }
        }
        #expect(try await store.load() == records, "seed \(seed)")
        #expect(try await SwiftDataStore.open(at: file).load() == records, "seed \(seed)")
    }

    /// A restore puts other records in place of all that is there, also when some of them are the same.
    @Test(arguments: 0..<24) func storageTakesOverOtherRecords(seed: Int) async throws {
        let store = try await SwiftDataStore.open(inMemory: true)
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
        let pet = pick(records.pets, using: &random), item = pick(records.items, using: &random), dose = pick(records.doses, using: &random), photo = pick(records.booklet, using: &random), vet = pick(records.vets, using: &random), weight = pick(records.weights, using: &random)
        let allergy = pick(records.allergies, using: &random), note = pick(records.notes, using: &random)
        switch Int.random(in: 0..<28, using: &random) {
        case 0, 1, 2:
            if let item { return [.saveDose(Dose(id: random.id(), itemID: item.id, given: today.adding(days: -step), nextDue: step.isMultiple(of: 3) ? nil : today, recorded: Date(timeIntervalSince1970: Double(step)), photo: photo?.id, vet: vet?.title, smallPrint: step.isMultiple(of: 2) ? SmallPrint(product: "टीका \(step)", batch: "A\(step)") : SmallPrint()))] }
        case 3, 4: if let pet { return [.saveItem(TrackedItem(id: random.id(), petID: pet.id, kind: .vaccine, name: "Rabies \(step)", firstDue: today))] }
        case 5: if var pet { pet.name = "छोटू \(step)"; pet.archived = today; pet.photo = random.id(); pet.tint = .own(OwnColor(red: 30, green: 144, blue: UInt8(step))); return [.savePet(pet)] }
        case 6: if var dose, step.isMultiple(of: 2) { dose.smallPrint = SmallPrint(batch: "B\(step)"); return [.saveDose(dose)] } else if let dose { return [.deleteDose(dose.id)] }
        case 7: if let item, step.isMultiple(of: 2) { return [.deleteItem(item.id)] }
        case 8, 9: if let pet { return [.savePhoto(BookletPhoto(id: random.id(), petID: pet.id, added: Date(timeIntervalSince1970: Double(step))))] }
        case 10: if var photo { photo.isDone.toggle(); return [.savePhoto(photo)] }
        case 11: if let photo { return [.deletePhoto(photo.id)] }
        case 13, 14: return [.saveVet(Vet(id: random.id(), name: "Dr \(step)", clinic: "नमस्ते", phones: [.init("98765 4321\(step % 10)", label: "mobile", isMobile: true), .init("1962")], addresses: ["Shop 14,\nPune", "B"], email: "a@b.in", note: "Sunday closed", copied: today))]
        case 15: if let vet, let pet { return records.linking(vet.id, to: [pet.id]) + [.saveVet(Vet(id: vet.id, clinic: "Renamed \(step)"))] }
        case 16: if let vet { return [.deleteVet(vet.id)] }
        case 17: if let item { return [step.isMultiple(of: 2) ? records.booking(item.id, on: today.adding(days: step)) : records.reminding(item.id, on: today)] }
        case 18: if let item { return [.deletePlan(item: item.id)] }
        case 19, 20: if let pet { return [.saveWeight(Weight(id: random.id(), petID: pet.id, day: today.adding(days: -step), grams: 4200 + step, recorded: Date(timeIntervalSince1970: Double(step))))] }
        case 21: if var weight { (weight.day, weight.grams) = (today, step + 1); return [.saveWeight(weight)] }
        case 22: if let weight { return [.deleteWeight(weight.id)] }
        case 23: if var pet { (pet.breed, pet.sex, pet.birth, pet.chip) = ("Indie \(step)", step.isMultiple(of: 2) ? .female : nil, [.day(today), .month(6, year: 2022), .year(2020), nil][step % 4], "9000 \(step)"); return [.savePet(pet)] }
        case 24: if let pet { return [.saveAllergy(Allergy(id: random.id(), petID: pet.id, what: "chicken \(step)", happened: "Itchy", level: step.isMultiple(of: 2) ? .serious : nil, added: Date(timeIntervalSince1970: Double(step))))] }
        case 25: if var allergy, step.isMultiple(of: 2) { allergy.level = .mild; return [.saveAllergy(allergy)] } else if let allergy { return [.deleteAllergy(allergy.id)] }
        case 26: if let pet { return [.saveNote(PetNote(id: random.id(), petID: pet.id, day: today.adding(days: -step), text: "पहला\n\(step)", recorded: Date(timeIntervalSince1970: Double(step))))] }
        case 27: if var note, step.isMultiple(of: 2) { note.text = "changed"; return [.saveNote(note)] } else if let note { return [.deleteNote(note.id)] }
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
        let store = try await SwiftDataStore.open(at: file)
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

    @Test func recordsOfTheThirdVersionSurviveTheUpdate() async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        let pet = UUID(), item = UUID(), dose = UUID(), page = UUID()
        do {
            let schema = Schema(versionedSchema: SchemaV3.self)
            let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: file, cloudKitDatabase: .none)))
            let loki = SchemaV3.PetRecord(), deworming = SchemaV3.ItemRecord(), given = SchemaV3.DoseRecord(), photo = SchemaV3.PhotoRecord()
            (loki.id, loki.name, loki.kind, loki.tint) = (pet, "Loki", "cat", "sand")
            (deworming.id, deworming.kind) = (item, "deworming")
            (given.id, given.given, given.nextDue, given.photo) = (dose, "2026-12-09", "2027-01-09", page)
            photo.id = page
            for record in [loki, deworming, given, photo] as [any PersistentModel] { context.insert(record) }
            (deworming.pet, given.item, photo.pet) = (loki, deworming, loki)
            try context.save()
        }
        let store = try await SwiftDataStore.open(at: file)
        var records = try await store.load()
        #expect(records.doses[dose] == Dose(id: dose, itemID: item, given: Day(2026, 12, 9), nextDue: Day(2027, 1, 9), recorded: .distantPast, photo: page))
        #expect(records.pets[pet]?.vets == [] && records.vets.isEmpty && records.plans.isEmpty)

        // What is new works on the old records.
        let vet = Vet(id: UUID(), name: "Dr Mehta", phones: [.init("98765 43210")])
        for changes in [[.saveVet(vet)] + records.linking(vet.id, to: []), [records.booking(item, on: Day(2027, 1, 4))]] { records.apply(changes); try await store.save(changes) }
        let link = records.linking(vet.id, to: [pet])
        records.apply(link)
        try await store.save(link)
        #expect(try await SwiftDataStore.open(at: file).load() == records && records.plan(of: item)?.booked == Day(2027, 1, 4) && records.pets[pet]?.usualVet == vet.id)
    }

    @Test func recordsOfTheFourthVersionSurviveTheUpdate() async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        let pet = UUID(), item = UUID(), dose = UUID(), vet = UUID()
        do {
            let schema = Schema(versionedSchema: SchemaV4.self)
            let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: file, cloudKitDatabase: .none)))
            let loki = SchemaV4.PetRecord(), deworming = SchemaV4.ItemRecord(), given = SchemaV4.DoseRecord(), mehta = SchemaV4.VetRecord(), plan = SchemaV4.PlanRecord()
            (loki.id, loki.name, loki.kind, loki.tint, loki.usualVet) = (pet, "Loki", "cat", "sand", vet)
            (deworming.id, deworming.kind) = (item, "deworming")
            (given.id, given.given, given.nextDue, given.vet) = (dose, "2026-12-09", "2027-01-09", "Dr Mehta")
            (mehta.id, mehta.name) = (vet, "Dr Mehta")
            (plan.after, plan.booked) = (dose, "2027-01-04")
            for record in [loki, deworming, given, mehta, plan] as [any PersistentModel] { context.insert(record) }
            (deworming.pet, given.item, plan.item, loki.vets) = (loki, deworming, deworming, [mehta])
            try context.save()
        }
        let store = try await SwiftDataStore.open(at: file)
        var records = try await store.load()
        #expect(records.doses[dose] == Dose(id: dose, itemID: item, given: Day(2026, 12, 9), nextDue: Day(2027, 1, 9), recorded: .distantPast, vet: "Dr Mehta"))
        #expect(records.pets[pet]?.usualVet == vet && records.plan(of: item)?.booked == Day(2027, 1, 4) && records.weights.isEmpty)

        // What is new works on the old records.
        let weight = Weight(id: UUID(), petID: pet, day: Day(2026, 12, 28), grams: 4200, recorded: .distantPast)
        records.apply([.saveWeight(weight)])
        try await store.save([.saveWeight(weight)])
        #expect(try await SwiftDataStore.open(at: file).load() == records && records.weights(of: pet) == [weight])
    }

    @Test func recordsOfTheFifthVersionSurviveTheUpdate() async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        let pet = UUID(), item = UUID(), dose = UUID(), weight = UUID()
        do {
            let schema = Schema(versionedSchema: SchemaV5.self)
            let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: file, cloudKitDatabase: .none)))
            let loki = SchemaV5.PetRecord(), deworming = SchemaV5.ItemRecord(), given = SchemaV5.DoseRecord(), weighed = SchemaV5.WeightRecord()
            (loki.id, loki.name, loki.kind, loki.tint) = (pet, "Loki", "cat", "sand")
            (deworming.id, deworming.kind) = (item, "deworming")
            (given.id, given.given, given.nextDue) = (dose, "2026-12-09", "2027-01-09")
            (weighed.id, weighed.day, weighed.grams) = (weight, "2026-12-28", 4200)
            for record in [loki, deworming, given, weighed] as [any PersistentModel] { context.insert(record) }
            (deworming.pet, given.item, weighed.pet) = (loki, deworming, loki)
            try context.save()
        }
        let store = try await SwiftDataStore.open(at: file)
        var records = try await store.load()
        #expect(records.pets[pet] == Pet(id: pet, name: "Loki", kind: .cat, tint: .sand, added: .distantPast) && records.weights[weight]?.grams == 4200 && records.doses[dose]?.nextDue == Day(2027, 1, 9))
        #expect(records.allergies.isEmpty && records.notes.isEmpty)

        // What is new works on the old records.
        var changed = try #require(records.pets[pet])
        (changed.breed, changed.sex, changed.birth, changed.chip) = ("Persian", .male, .month(6, year: 2022), "900000000000001")
        let changes = [Records.Change.savePet(changed), .saveAllergy(Allergy(id: UUID(), petID: pet, what: "chicken", level: .mild, added: .distantPast)), .saveNote(PetNote(id: UUID(), petID: pet, day: today, text: "Hello", recorded: .distantPast))]
        records.apply(changes)
        try await store.save(changes)
        #expect(try await SwiftDataStore.open(at: file).load() == records && records.pets[pet]?.birth == .month(6, year: 2022))
    }

    @Test func recordsOfTheSixthVersionSurviveTheUpdate() async throws {
        let folder = try newFolder(), file = folder.appending(path: "records.store")
        defer { try? FileManager.default.removeItem(at: folder) }
        let pet = UUID(), item = UUID(), dose = UUID(), photo = UUID(), vet = UUID()
        do {
            let schema = Schema(versionedSchema: SchemaV6.self)
            let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: file, cloudKitDatabase: .none)))
            let loki = SchemaV6.PetRecord(), rabies = SchemaV6.ItemRecord(), given = SchemaV6.DoseRecord(), page = SchemaV6.PhotoRecord(), mehta = SchemaV6.VetRecord()
            (loki.id, loki.name, loki.kind, loki.tint, loki.birth, loki.usualVet) = (pet, "Loki", "cat", "sand", "2022-06", vet)
            (rabies.id, rabies.kind, rabies.name) = (item, "vaccine", "Rabies")
            (given.id, given.given, given.nextDue, given.photo, given.vet) = (dose, "2026-12-09", "2027-12-09", photo, "Dr Mehta")
            (page.id, mehta.id, mehta.name) = (photo, vet, "Dr Mehta")
            for record in [loki, rabies, given, page, mehta] as [any PersistentModel] { context.insert(record) }
            (rabies.pet, given.item, page.pet, loki.vets) = (loki, rabies, loki, [mehta])
            try context.save()
        }
        let store = try await SwiftDataStore.open(at: file)
        var records = try await store.load()
        let old = Dose(id: dose, itemID: item, given: Day(2026, 12, 9), nextDue: Day(2027, 12, 9), recorded: .distantPast, photo: photo, vet: "Dr Mehta")
        #expect(records.doses == [dose: old] && records.pets[pet]?.birth == .month(6, year: 2022) && records.pets[pet]?.usualVet == vet && records.booklet[photo]?.petID == pet)

        // What is new works on the old records.
        var changed = old
        changed.smallPrint = SmallPrint(product: "Rabivax", batch: "A214 B03")
        records.apply([.saveDose(changed)])
        try await store.save([.saveDose(changed)])
        #expect(try await SwiftDataStore.open(at: file).load() == records && records.doses[dose]?.smallPrint.batch == "A214 B03")
    }

    @Test(arguments: [\PetRecord.archived, \.birth]) func aDateThatCannotBeReadIsNeverSilentlyDropped(date: ReferenceWritableKeyPath<PetRecord, String?> & Sendable) async throws {
        let store = try await SwiftDataStore.open(inMemory: true)
        let pet = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
        try await store.save([.savePet(pet)])
        try await store.damage(date)
        await #expect(throws: SwiftDataStore.Problem.self) { try await store.load() }
    }

    @Test func draftsSurviveAndADamagedFileIsIgnored() throws {
        let folder = try newFolder(), drafts = FileDraftStore(folder: folder), pet = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(drafts.load().isEmpty)
        drafts.save([pet.id: AddMachine.newSticker(for: pet)])
        #expect(drafts.load()[pet.id]?.name == "Bruno")
        let records = Records(pets: [pet], items: [], doses: []), today = Day(2026, 12, 28)
        let visit = VisitMachine.new(id: UUID(), list: DueList(records, today: today), records: records, today: today)
        #expect(drafts.loadVisits().isEmpty)
        drafts.save(visits: [visit])
        #expect(drafts.loadVisits() == [visit] && drafts.load().count == 1)
        try Data("oops".utf8).write(to: folder.appending(path: "drafts.json"))
        #expect(drafts.load().isEmpty)
    }

    /// On the main thread every save would hold up the screen.
    @Test @MainActor func aStoreOpenedFromTheScreenWorksElsewhere() async throws {
        let store = try await SwiftDataStore.open(inMemory: true)
        #expect(await !store.isOnMainThread)
    }
}

extension SwiftDataStore {
    func damage(_ date: ReferenceWritableKeyPath<PetRecord, String?> & Sendable) throws {
        for pet in try modelContext.fetch(FetchDescriptor<PetRecord>()) { pet[keyPath: date] = "2027-02-31" }
        try modelContext.save()
    }

    var isOnMainThread: Bool { Thread.isMainThread }
}
