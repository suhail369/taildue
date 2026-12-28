import Domain
import Foundation
@testable import Services
import Testing

struct BackupFileTests {
    /// Moving to a new phone: the same records, the same photos and the same reminders.
    @Test(arguments: [true, false]) func aNewPhoneGetsEverythingBack(fromFolder: Bool) async throws {
        let old = try TestPhone()
        let bruno = try await old.addPet("Bruno", photo: 0.8), chhotu = try await old.addPet("छोटू", photo: 0.2, page: 0.5)
        _ = try await old.addPet("Loki")
        try await old.pickFolder()
        #expect(old.state.trouble == nil && old.state.last?.file == "2026-12-28 TailDue.json" && old.state.folder?.name == "TailDue")
        let source = fromFolder ? RestoreMachine.Source.folder(old.folder) : .file(try await old.backups.makeFile(of: old.backup))

        let new = try TestPhone()
        #expect(try await new.restore(source) == 0)
        #expect(new.records == old.records)
        #expect(new.records.photos.count == 3 && new.records.photos.isSuperset(of: [bruno.photo!, chhotu.photo!]))
        for photo in new.records.photos { #expect(new.photos.data(photo) == old.photos.data(photo)) }
        func reminders(_ phone: TestPhone) -> [PlannedReminder] {
            ReminderPlan(DueList(phone.records, today: phone.today), earliest: phone.today, settings: ReminderSettings(), limit: 64).reminders
        }
        #expect(reminders(new) == reminders(old) && !reminders(new).isEmpty)
        #expect(await new.backups.madeBeforeRestore() == nil, "there was nothing to keep")
    }

    @Test func theFolderKeepsEveryPhotoOnceAndOneFileADay() async throws {
        let phone = try TestPhone(), bruno = try await phone.addPet("Bruno", photo: 0.8)
        let photo = "TailDue photos/\(bruno.photo!.uuidString).jpg"
        try await phone.pickFolder()
        phone.today = phone.today.adding(days: 1)
        _ = try await phone.addPet("Loki")
        await phone.leaveApp()
        _ = try await phone.addPet("Tara")
        await phone.leaveApp()
        #expect(try phone.files == ["2026-12-28 TailDue.json", "2026-12-29 TailDue.json", "TailDue photos", photo])
        let copies = await phone.backups.open(.folder(phone.folder), nil)
        #expect(copies.copies.map(\.day) == [Day(2026, 12, 29), Day(2026, 12, 28)])
        #expect(try copies.content.get().backup.records == phone.records)
        #expect(try await phone.backups.open(.folder(phone.folder), BackupName(day: Day(2026, 12, 28))).content.get().backup.records.pets.count == 1)

        // Deleted in the app, but the first day still needs its photo.
        phone.records.apply([.deletePet(bruno.id)])
        await phone.leaveApp()
        #expect(try phone.files.contains(photo))
        try FileManager.default.removeItem(at: phone.folder.appending(path: "2026-12-28 TailDue.json"))
        _ = try await phone.addPet("Moti")
        await phone.leaveApp()
        #expect(try !phone.files.contains(photo), "no copy needs it any more")
    }

    /// A file the app cannot look into may be the one that needs the photo.
    @Test func photosStayWhenAFileCannotBeRead() async throws {
        let phone = try TestPhone(), bruno = try await phone.addPet("Bruno", photo: 0.8)
        try await phone.pickFolder()
        let locked = phone.folder.appending(path: "2026-12-28 TailDue.json")
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: locked.path)
        phone.today = phone.today.adding(days: 1)
        phone.records.apply([.deletePet(bruno.id)])
        _ = try await phone.addPet("Loki")
        await phone.leaveApp()
        #expect(phone.state.trouble == nil)
        #expect(try phone.files.contains("TailDue photos/\(bruno.photo!.uuidString).jpg"))
    }

    @Test func twoPhonesInOneFolderLeaveEachOtherAlone() async throws {
        let one = try TestPhone(), two = try TestPhone(folder: one.folder)
        _ = try await one.addPet("Bruno")
        _ = try await two.addPet("Loki")
        try await one.pickFolder()
        try await two.pickFolder()
        _ = try await one.addPet("Tara")
        await one.leaveApp()
        #expect(try one.files == ["2026-12-28 TailDue (2).json", "2026-12-28 TailDue.json"])
        #expect(try Backup(file: Data(contentsOf: one.folder.appending(path: "2026-12-28 TailDue (2).json"))).records == two.records)
    }

    // MARK: What can go wrong

    @Test func aFolderThatIsGoneIsSaid() async throws {
        let phone = try TestPhone()
        _ = try await phone.addPet("Bruno")
        try await phone.pickFolder()
        try FileManager.default.removeItem(at: phone.folder)
        _ = try await phone.addPet("Loki")
        await phone.leaveApp()
        #expect(phone.state.trouble == .folderGone && !phone.state.isSaving)
        #expect(await phone.backups.open(.folder(phone.folder), nil).content == .failure(.cannotOpen))
    }

    /// Nothing was recorded meanwhile, so only looking for the files can tell.
    @Test func whatTheOwnerDeletedIsNoticed() async throws {
        let phone = try TestPhone()
        _ = try await phone.addPet("Bruno", photo: 0.2)
        try await phone.pickFolder()
        let files = try phone.files
        for deleted in ["2026-12-28 TailDue.json", "TailDue photos"] {
            try FileManager.default.removeItem(at: phone.folder.appending(path: deleted))
            await phone.leaveApp()
            #expect(try phone.files == files && phone.state.trouble == nil, "saved again")
        }
        try FileManager.default.removeItem(at: phone.folder)
        await phone.leaveApp()
        #expect(phone.state.trouble == .folderGone)
    }

    @Test func aFolderThatRefusesKeepsTheEarlierCopy() async throws {
        let phone = try TestPhone()
        _ = try await phone.addPet("Bruno")
        try await phone.pickFolder()
        let before = try Data(contentsOf: phone.folder.appending(path: "2026-12-28 TailDue.json"))
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: phone.folder.path)
        _ = try await phone.addPet("Loki")
        await phone.leaveApp()
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: phone.folder.path)
        #expect(phone.state.trouble != nil)
        #expect(try Data(contentsOf: phone.folder.appending(path: "2026-12-28 TailDue.json")) == before)
        await phone.leaveApp()
        #expect(phone.state.trouble == nil, "it works again")
    }

    @Test func fullIsToldApartFromGone() {
        #expect(BackupMachine.Trouble(CocoaError(.fileWriteOutOfSpace)) == .noRoom)
        #expect(BackupMachine.Trouble(NSError(domain: NSCocoaErrorDomain, code: 512, userInfo: [NSUnderlyingErrorKey: POSIXError(.ENOSPC)])) == .noRoom)
        #expect(BackupMachine.Trouble(CocoaError(.fileNoSuchFile)) == .folderGone)
        #expect(BackupMachine.Trouble(CancellationError()) == .unknown)
    }

    @Test func otherFilesAreRefused() async throws {
        let phone = try TestPhone(), file = phone.root.appending(path: "some.zip")
        func trouble() async -> RestoreMachine.Trouble? { if case .failure(let trouble) = await phone.backups.open(.file(file), nil).content { trouble } else { nil } }
        #expect(await trouble() == .cannotOpen)
        try Data("PK is not enough".utf8).write(to: file)
        #expect(await trouble() == .notABackup)
        var zip = try Zip.Writer(file)
        try zip.add("holiday.txt", Data("hello".utf8))
        try zip.finish()
        #expect(await trouble() == .notABackup)
        #expect(await phone.backups.open(.folder(phone.folder), nil).content == .failure(.noCopies))
    }

    /// One wrong byte anywhere is noticed, or it does not matter. It never gives other records or another photo.
    @Test func damageIsAlwaysNoticed() async throws {
        let phone = try TestPhone(), photo = try #require(try await phone.addPet("Bruno", photo: 0.8).photo)
        let good = try Data(contentsOf: await phone.backups.makeFile(of: phone.backup)), picture = phone.photos.data(photo)
        for place in good.indices {
            var bad = good
            bad[place] ^= 0x41
            guard let file = try? BackupBundle(bad) else { continue }
            #expect(file.backup.records == phone.records, "byte \(place)")
            #expect(file.photo(photo) == nil || file.photo(photo) == picture, "byte \(place)")
        }
        for size in stride(from: 0, to: good.count, by: 97) { #expect((try? BackupBundle(good.prefix(size))) == nil, "cut off after \(size)") }
    }

    // MARK: Going back

    @Test func whatWasReplacedCanComeBack() async throws {
        let phone = try TestPhone(), other = try TestPhone(), bruno = try await phone.addPet("Bruno", photo: 0.8)
        _ = try await other.addPet("Loki")
        let before = phone.records, picture = phone.photos.data(bruno.photo!)
        try await phone.restore(.file(other.backups.makeFile(of: other.backup)))
        #expect(phone.records == other.records)
        await phone.photos.removeAll(except: phone.records.photos)
        #expect(await phone.backups.madeBeforeRestore() == phone.today.date(in: .gmt))

        try await phone.restore(.beforeRestore)
        #expect(phone.records == before && phone.photos.data(bruno.photo!) == picture)
        try await phone.restore(.beforeRestore)
        #expect(phone.records == other.records, "and back again")
    }

    /// The owner restored a wrong backup, and then a second restore fails on a full phone. What the first one replaced is still the only copy of it.
    @Test func aRestoreThatFailsKeepsWhatAnEarlierOneKept() async throws {
        let phone = try TestPhone(), other = try TestPhone()
        _ = try await phone.addPet("Bruno", photo: 0.8)
        _ = try await other.addPet("Loki")
        let bruno = phone.records, loki = RestoreMachine.Source.file(try await other.backups.makeFile(of: other.backup))

        // The very first one fails. There is nothing to bring back, because nothing was replaced.
        _ = try await phone.backups.prepareRestore(of: other.backup, from: loki, keeping: phone.backup)
        await phone.backups.finishRestore(worked: false, keeping: phone.backup)
        #expect(await phone.backups.madeBeforeRestore() == nil)

        try await phone.restore(loki)
        phone.today = phone.today.adding(days: 1)
        _ = try await phone.backups.prepareRestore(of: other.backup, from: loki, keeping: phone.backup)
        await phone.backups.finishRestore(worked: false, keeping: phone.backup)
        #expect(try await phone.backups.open(.beforeRestore, nil).content.get().backup.records == bruno)
        try await phone.restore(.beforeRestore)
        #expect(phone.records == bruno)
    }

    @Test func theSampleOfVersion2StillOpens() async throws {
        let shared = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../shared/backups")
        let phone = try TestPhone()
        #expect(try await phone.restore(.file(shared.appending(path: "version-2.zip"))) == 0)
        #expect(try phone.records == Backup(file: Data(contentsOf: shared.appending(path: "version-2.json"))).records)
        #expect(phone.records.photos.count == 4 && phone.records.photos.allSatisfy(phone.photos.has))
    }

    @Test func theSampleOfVersion1StillOpens() async throws {
        let shared = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../shared/backups")
        let phone = try TestPhone()
        #expect(try await phone.restore(.file(shared.appending(path: "version-1.zip"))) == 0)
        #expect(try phone.records == Backup(file: Data(contentsOf: shared.appending(path: "version-1.json"))).records)
        #expect(phone.records.photos.allSatisfy(phone.photos.has))
        #expect(try await TestPhone().restore(.file(shared.appending(path: "version-1.json"))) == 1, "a single day's file has no photos in it")
    }
}
