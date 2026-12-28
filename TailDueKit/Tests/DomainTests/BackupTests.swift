import Domain
import Foundation
import Testing

struct BackupTests {
    struct Name: Decodable { let why: String, file: String, day: Day?, number: Int? }

    let bruno = Pet(id: UUID(), name: "Bruno", kind: .dog, tint: .own(OwnColor(red: 30, green: 144, blue: 255)), photo: UUID(), archived: Day(2026, 11, 2), added: Date(timeIntervalSince1970: 1.5))

    var records: Records {
        let rabies = TrackedItem(id: UUID(), petID: bruno.id, kind: .vaccine, name: "Rabies", firstDue: Day(2027, 2, 28))
        let page = BookletPhoto(id: UUID(), petID: bruno.id, added: Date(timeIntervalSince1970: 2.5), isDone: true)
        return Records(pets: [bruno], items: [rabies], doses: [Dose(id: UUID(), itemID: rabies.id, given: Day(2026, 12, 28), nextDue: Day(2027, 12, 28), recorded: Date(timeIntervalSince1970: 1_798_450_860.123), photo: page.id)], booklet: [page])
    }

    func sample(_ name: String) throws -> Data {
        try Data(contentsOf: URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../shared/backups/\(name)"))
    }

    @Test func aBackupGivesBackTheSameRecords() throws {
        let backup = Backup(of: records, made: Date(timeIntervalSince1970: 1_798_450_860.123))
        #expect(try Backup(file: backup.file()) == backup)
    }

    /// A field added to the app but forgotten in the file would be lost by every restore. When this fails, add it to `BackupLayout` and to the samples.
    @Test func nothingTheAppStoresIsForgotten() throws {
        let item = try #require(records.items.values.first), dose = try #require(records.doses.values.first), page = try #require(records.booklet.values.first)
        #expect([Mirror(reflecting: bruno), Mirror(reflecting: item), Mirror(reflecting: dose), Mirror(reflecting: page)].map(\.children.count) == [7, 5, 6, 4])
        #expect(Mirror(reflecting: records).children.count == 4)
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
        #expect(Records(pets: Array(changed.pets.values), items: Array(changed.items.values), doses: Array(changed.doses.values), booklet: Array(changed.booklet.values)).fingerprint == before)
        var pet = bruno
        pet.photo = UUID()
        changed.apply([.savePet(pet)])
        #expect(changed.fingerprint != before)
        let after = changed.fingerprint
        changed.apply(changed.booklet.keys.map(Records.Change.deletePhoto))
        #expect(changed.fingerprint != after)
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
