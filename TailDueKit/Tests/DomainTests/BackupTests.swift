import Domain
import Foundation
import Testing

struct BackupTests {
    struct Name: Decodable { let why: String, file: String, day: Day?, number: Int? }

    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .own(OwnColor(red: 30, green: 144, blue: 255)), photo: UUID(), archived: Day(2026, 11, 2), added: Date(timeIntervalSince1970: 1.5),
                    breed: "Indie", sex: .male, birth: .month(6, year: 2022), chip: "900 000 000 000 001")

    var records: Records {
        let rabies = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies", firstDue: Day(2027, 2, 28))
        let page = BookletPhoto(id: UUID(), petID: bruno.id, added: Date(timeIntervalSince1970: 2.5), isDone: true)
        let vet = Vet(id: UUID(), name: "Dr Mehta", clinic: "City Pet Clinic", phones: [.init("98765 43210", label: "mobile", isMobile: true)], addresses: ["Pune"], email: "a@b.in", note: "Sunday", copied: Day(2026, 12, 20))
        let weight = Weight(id: UUID(), petID: bruno.id, day: Day(2026, 12, 28), grams: 24_350, recorded: Date(timeIntervalSince1970: 3.5))
        let allergy = Allergy(id: UUID(), petID: bruno.id, what: "penicillin", happened: "Swollen face", level: .serious, added: Date(timeIntervalSince1970: 4.5))
        let note = PetNote(id: UUID(), petID: bruno.id, day: Day(2026, 10, 4), text: "Changed food", recorded: Date(timeIntervalSince1970: 5.5))
        var pet = bruno
        (pet.vets, pet.usualVet) = ([vet.id], vet.id)
        return Records(pets: [pet], items: [rabies], doses: [Dose(id: UUID(), itemID: rabies.id, given: Day(2026, 12, 28), nextDue: Day(2027, 12, 28), recorded: Date(timeIntervalSince1970: 1_798_450_860.123), photo: page.id, vet: "Dr Rao", smallPrint: SmallPrint(product: "Rabivax", batch: "A214B03"))], booklet: [page], weights: [weight], allergies: [allergy], notes: [note], vets: [vet], plans: [VisitPlan(itemID: rabies.id, after: UUID(), booked: Day(2027, 1, 4), again: Day(2027, 1, 5))])
    }

    func sample(_ name: String) throws -> Data {
        try Data(contentsOf: URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../shared/backups/\(name)"))
    }

    @Test func aBackupGivesBackTheSameRecords() throws {
        let backup = Backup(of: records, made: Date(timeIntervalSince1970: 1_798_450_860.123))
        #expect(try Backup(file: backup.file()) == backup)
    }

    /// A field added to the app but forgotten in the file would be lost by every restore. When this fails, add it to `BackupLayout` and to the samples.
    /// A late Undo can bring back a dose whose pet is gone by then. It must never come back alone, or no backup made after that could be restored.
    @Test func aLateUndoLeavesNothingThatCannotBeRestored() throws {
        let kaju = Pet(id: UUID(), name: "Kaju", kind: .cat, tint: .rose, added: .distantPast), rabies = TrackedItem(id: UUID(), petID: kaju.id, kind: .vaccine, name: "Rabies")
        let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast), dose = Dose(id: UUID(), itemID: rabies.id, given: Day(2026, 12, 1), nextDue: nil, recorded: .distantPast)
        var records = Records(pets: [kaju, bruno], items: [rabies], doses: [dose])
        let undo = records.undo(of: [.deleteDose(dose.id)])
        records.apply([.deleteDose(dose.id)])
        records.apply([.deletePet(kaju.id)])
        records.apply(undo)
        #expect(records == Records(pets: [bruno], items: [], doses: []))
        #expect(try Backup(file: Backup(of: records, made: .distantPast).file()).records == records)
    }

    /// The same for everything an owner can do, with every Undo as late as it likes.
    @Test func everythingTheOwnerDoesCanBeRestored() throws {
        for seed in 0..<400 {
            var random = Seeded(seed), records = Records(), undos: [[Records.Change]] = []
            for _ in 0..<40 {
                if Int.random(in: 0..<4, using: &random) == 0, let undo = undos.randomElement(using: &random) { records.apply(undo) } else {
                    let change = ReminderTests.change(to: records, today: Day(2026, 12, 28), using: &random)
                    undos.append(records.undo(of: [change]))
                    records.apply([change])
                }
            }
            guard !records.isEmpty else { continue }
            #expect(try Backup(file: Backup(of: records, made: .distantPast).file()).records.fingerprint == records.fingerprint, "seed \(seed)")
        }
    }

    @Test func nothingTheAppStoresIsForgotten() throws {
        let item = try #require(records.items.values.first), dose = try #require(records.doses.values.first), page = try #require(records.booklet.values.first)
        let vet = try #require(records.vets.values.first), plan = try #require(records.plans.values.first), weight = try #require(records.weights.values.first)
        let allergy = try #require(records.allergies.values.first), note = try #require(records.notes.values.first)
        #expect([Mirror(reflecting: bruno), Mirror(reflecting: item), Mirror(reflecting: dose), Mirror(reflecting: page), Mirror(reflecting: dose.smallPrint)].map(\.children.count) == [13, 5, 8, 4, 2])
        #expect([Mirror(reflecting: vet), Mirror(reflecting: vet.phones[0]), Mirror(reflecting: plan), Mirror(reflecting: weight), Mirror(reflecting: allergy), Mirror(reflecting: note)].map(\.children.count) == [8, 3, 4, 5, 6, 5])
        #expect(Mirror(reflecting: records).children.count == 9)
    }

    @Test func theSampleOfVersion1IsReadAndWrittenAsBefore() throws {
        let file = try sample("version-1.json"), backup = try Backup(file: file), records = backup.records
        #expect(records.pets.count == 2 && records.items.count == 3 && records.doses.count == 3 && backup.photos.count == 1)
        let bruno = try #require(records.pets.values.first { $0.name == "Bruno" }), chhotu = try #require(records.pets.values.first { $0.name == "छोटू \"Chhotu\"" })
        #expect(bruno.tint.text == "#1E90FF" && bruno.photo != nil && chhotu.archived == Day(2026, 11, 2) && chhotu.kind == .cat)
        #expect(DueList(records, today: Day(2026, 12, 28)).entries.map(\.next) == [Day(2027, 2, 28), Day(2027, 12, 28)])
        #expect(String(decoding: try backup.file(), as: UTF8.self) + "\n" == String(decoding: file, as: UTF8.self))
    }

    @Test func theSampleOfVersion2IsReadAndWrittenAsBefore() throws {
        let file = try sample("version-2.json"), backup = try Backup(file: file), records = backup.records
        let loki = try #require(records.pets.values.first), pages = records.booklet(of: loki.id)
        #expect(pages.map { records.note(on: $0) } == [.doses(2), .noDates, .done] && backup.photos.count == 4)
        #expect(String(decoding: try backup.file(), as: UTF8.self) + "\n" == String(decoding: file, as: UTF8.self))

        let text = String(decoding: file, as: UTF8.self), wrong = text.replacingOccurrences(of: "\"photo\" : \"00000000-0000-4000-8000-00000000F011\"", with: "\"photo\" : \"00000000-0000-4000-8000-00000000F099\"")
        #expect(wrong != text)
        #expect(throws: Backup.Problem.damaged, "a dose points at a photo that is not there") { try Backup(file: Data(wrong.utf8)) }
    }

    @Test func theSampleOfVersion3IsReadAndWrittenAsBefore() throws {
        let file = try sample("version-3.json"), backup = try Backup(file: file), records = backup.records
        let kaju = try #require(records.petsByName.first), mehta = try #require(records.usualVet(of: kaju))
        #expect(kaju.vets.count == 2 && mehta.call?.label == "work" && mehta.message?.label == "mobile" && mehta.copied == Day(2026, 12, 20))
        #expect(records.vetsByName.map(\.title) == ["Dr Mehta", "पंजा Clinic"] && records.petsByName.last?.usualVet == nil)
        #expect(Set(records.doses.values.compactMap(\.vet)) == ["Dr Mehta", "Dr Rao, who is not saved any more"])
        #expect(DueList(records, today: Day(2026, 12, 28)).entries.map(\.state) == [.overdue(days: 8), .booked(Day(2027, 1, 4), inDays: 7), .noDate])
        #expect(String(decoding: try backup.file(), as: UTF8.self) + "\n" == String(decoding: file, as: UTF8.self))

        let wrong = String(decoding: file, as: UTF8.self).replacingOccurrences(of: "\"usualVet\" : \"00000000-0000-4000-8000-0000000000C1\"", with: "\"usualVet\" : \"00000000-0000-4000-8000-0000000000C9\"")
        #expect(throws: Backup.Problem.damaged, "a pet points at a vet that is not there") { try Backup(file: Data(wrong.utf8)) }
    }

    @Test func theSampleOfVersion4IsReadAndWrittenAsBefore() throws {
        let file = try sample("version-4.json"), backup = try Backup(file: file), records = backup.records
        let mithu = try #require(records.petsByName.first), weights = records.weights(of: mithu.id)
        #expect(weights.map(\.grams) == [4500, 4200, 4250] && weights.map(\.day) == [Day(2026, 10, 4), Day(2026, 12, 28), Day(2026, 12, 28)], "two on one day stay in the order in which they were typed")
        #expect(String(decoding: try backup.file(), as: UTF8.self) + "\n" == String(decoding: file, as: UTF8.self))

        for grams in ["0", "-4200", "4200.5", "99999999"] {
            let wrong = String(decoding: file, as: UTF8.self).replacingOccurrences(of: "\"grams\" : 4200", with: "\"grams\" : \(grams)")
            #expect(throws: Backup.Problem.damaged, "\(grams) grams") { try Backup(file: Data(wrong.utf8)) }
        }
    }

    @Test func theSampleOfVersion5IsReadAndWrittenAsBefore() throws {
        let file = try sample("version-5.json"), backup = try Backup(file: file), records = backup.records, pets = records.petsByName
        #expect(pets.map(\.name) == ["Bruno", "Mithu", "Simba"] && pets.map(\.birth) == [.month(6, year: 2022), .day(Day(2026, 8, 1)), .year(2011)] && pets.map(\.sex) == [.male, nil, .female])
        #expect(records.allergies(of: pets[0].id).map(\.what) == ["penicillin", "chicken", "शैम्पू"] && records.allergies(of: pets[0].id).map(\.level) == [.serious, .mild, nil])
        #expect(records.notes(of: pets[0].id).map(\.day) == [Day(2026, 12, 28), Day(2026, 10, 4)] && pets[0].chip == "900 000 000 000 001" && pets[0].breed == "Indie")
        #expect(String(decoding: try backup.file(), as: UTF8.self) + "\n" == String(decoding: file, as: UTF8.self))
        for (old, new) in [("\"2022-06\"", "\"2022-13\""), ("\"serious\"", "\"deadly\""), ("\"male\"", "\"maybe\""), ("000000000602", "000000000601"), ("000000000702", "000000000701")] {
            let wrong = String(decoding: file, as: UTF8.self).replacingOccurrences(of: old, with: new)
            #expect(throws: Backup.Problem.damaged, "\(old) became \(new)") { try Backup(file: Data(wrong.utf8)) }
        }
    }

    @Test func eachDetailAloneRaisesTheVersion() throws {
        let plain = Pet(id: UUID(), name: "Loki", kind: .cat, tint: .sand, added: .distantPast)
        func version(_ change: (inout Pet) -> Void) throws -> Bool {
            var pet = plain
            change(&pet)
            return String(decoding: try Backup(of: Records(pets: [pet], items: [], doses: []), made: .distantPast).file(), as: UTF8.self).contains("\"version\" : 5")
        }
        #expect(try !version { _ in } && version { $0.breed = "Persian" } && version { $0.sex = .female } && version { $0.birth = .year(2020) } && version { $0.chip = "1" })
    }

    @Test func theSampleOfVersion6IsReadAndWrittenAsBefore() throws {
        let file = try sample("version-6.json"), backup = try Backup(file: file), records = backup.records
        let loki = try #require(records.petsByName.first), licence = try #require(records.licence(of: loki.id)), papers = records.doses(of: licence.id)
        #expect(papers.map(\.nextDue) == [Day(2027, 3, 31), Day(2026, 3, 31)] && papers.map(\.photo) == [records.booklet(of: loki.id).first?.id, nil])
        #expect(records.treatments(of: loki.id).map(\.name) == ["Rabies"] && DueList(records, today: Day(2026, 12, 28)).entries.map(\.state) == [.later, .later])
        #expect(String(decoding: try backup.file(), as: UTF8.self) + "\n" == String(decoding: file, as: UTF8.self))
    }

    @Test func theSampleOfVersion7IsReadAndWrittenAsBefore() throws {
        let file = try sample("version-7.json"), backup = try Backup(file: file), records = backup.records
        let bruno = try #require(records.petsByName.first), items = records.treatments(of: bruno.id)
        #expect(items.map { records.doses(of: $0.id).map(\.smallPrint) } == [[SmallPrint(batch: "ए-2026/114")], [SmallPrint(product: "Rabivax", batch: "A214 B03"), SmallPrint(product: "Rabivax")]])
        #expect(String(decoding: try backup.file(), as: UTF8.self) + "\n" == String(decoding: file, as: UTF8.self))
    }

    @Test func theVersionIsRaisedOnlyWhenItHasTo() throws {
        let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .sky, added: .distantPast)
        func version(_ records: Records) throws -> Bool { String(decoding: try Backup(of: records, made: .distantPast).file(), as: UTF8.self).contains("\"version\" : 3") }
        let item = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies")
        func with(vet: String?) -> Records { Records(pets: [bruno], items: [item], doses: [Dose(id: UUID(), itemID: item.id, given: Day(2026, 12, 28), nextDue: nil, recorded: .distantPast, vet: vet)]) }
        #expect(try !version(with(vet: nil)) && version(with(vet: "Dr Mehta")), "an older app would lose the name")
        for print in [SmallPrint(product: "Rabivax"), SmallPrint(batch: "A214B03")] {
            let dose = Dose(id: UUID(), itemID: item.id, given: Day(2026, 12, 28), nextDue: nil, recorded: .distantPast, smallPrint: print)
            #expect(String(decoding: try Backup(of: Records(pets: [bruno], items: [item], doses: [dose]), made: .distantPast).file(), as: UTF8.self).contains("\"version\" : 7"))
        }
    }

    @Test func aFileThatIsNotRightSaysWhatIsWrong() throws {
        func problem(_ file: Data) -> Backup.Problem? {
            do throws(Backup.Problem) { _ = try Backup(file: file); return nil } catch { return error }
        }
        #expect(problem(Data()) == .notABackup)
        #expect(problem(Data("{\"format\": \"MyMoney backup\", \"version\": 1}".utf8)) == .notABackup)
        #expect(try problem(sample("newer-version.json")) == .tooNew)

        let good = String(decoding: try sample("version-1.json"), as: UTF8.self)
        for (old, new) in [("2024-02-29", "2023-02-29"), ("\"dog\"", "\"dragon\""), ("#1E90FF", "blue-ish"), ("000000000102", "000000000101"), ("\"given\" : \"2026-10-01\",", "")] {
            #expect(good.contains(old))
            #expect(problem(Data(good.replacingOccurrences(of: old, with: new).utf8)) == .damaged, "\(old) became \(new)")
        }
        #expect(problem(Data(good.prefix(good.count / 2).utf8)) == .damaged, "cut off halfway")
        #expect(throws: Backup.Problem.damaged) { try Backup(of: Records(), made: .now).file() }
    }

    @Test func fingerprintFollowsTheRecords() {
        var changed = records
        let before = changed.fingerprint
        #expect(Records(pets: Array(changed.pets.values), items: Array(changed.items.values), doses: Array(changed.doses.values), booklet: Array(changed.booklet.values), weights: Array(changed.weights.values), allergies: Array(changed.allergies.values), notes: Array(changed.notes.values), vets: Array(changed.vets.values), plans: Array(changed.plans.values)).fingerprint == before)
        var pet = bruno
        pet.photo = UUID()
        changed.apply([.savePet(pet)])
        #expect(changed.fingerprint != before)
        let after = changed.fingerprint
        changed.apply(changed.booklet.keys.map(Records.Change.deletePhoto))
        #expect(changed.fingerprint != after)
        let numbered = changed.fingerprint
        changed.apply(changed.doses.values.map { var dose = $0; dose.smallPrint.batch = "A214B08"; return .saveDose(dose) })
        #expect(changed.fingerprint != numbered)
        let last = changed.fingerprint
        changed.apply(changed.vets.values.map { var vet = $0; vet.note = "Open at night"; return .saveVet(vet) })
        #expect(changed.fingerprint != last)
        let end = changed.fingerprint
        changed.apply(changed.weights.keys.map(Records.Change.deleteWeight))
        #expect(changed.fingerprint != end)
        for change in [Records.Change.savePet(bruno)] + changed.allergies.keys.map(Records.Change.deleteAllergy) + changed.notes.keys.map(Records.Change.deleteNote) {
            let before = changed.fingerprint
            if case .savePet(var pet) = change { pet.birth = .year(2022); changed.apply([.savePet(pet)]) } else { changed.apply([change]) }
            #expect(changed.fingerprint != before)
        }
    }

    // MARK: Names

    @Test func onlyTheAppsOwnNamesAreRead() throws {
        for example in try JSONDecoder().decode([Name].self, from: sample("names.json")) {
            let name = BackupName(file: example.file)
            #expect(name?.day == example.day && name?.number == example.number, "\(example.why)")
        }
    }

    @Test func aFileOfAnotherPhoneIsNeverWrittenOver() {
        let today = Day(2026, 12, 28), first = "2026-12-28 TailDue.json"
        #expect(BackupName.next(on: today, replacing: nil, taken: []).file == first)
        #expect(BackupName.next(on: today, replacing: nil, taken: [first]).file == "2026-12-28 TailDue (2).json")
        #expect(BackupName.next(on: today, replacing: first, taken: [first]).file == first)
        #expect(BackupName.next(on: today, replacing: "2026-12-27 TailDue.json", taken: ["2026-12-27 TailDue.json"]).file == first)
    }

    @Test func thirtyDaysStay() {
        let days = (0..<40).map { Day(2026, 12, 28).adding(days: -7 * $0) }
        let files = Set(days.map { BackupName(day: $0).file } + ["2026-12-28 TailDue (2).json", "2001-01-01 Notes.json"])
        #expect(BackupName.tooOld(in: files).map(\.day) == days.suffix(10).sorted())
        #expect(BackupName.tooOld(in: Set(files.sorted().suffix(20))).isEmpty)
    }
}
