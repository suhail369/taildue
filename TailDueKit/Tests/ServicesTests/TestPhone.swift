import CoreGraphics
import Domain
import Foundation
import ImageIO
@testable import Services
import Testing
import UniformTypeIdentifiers

/// A phone of its own that saves copies to a folder. Every file is real, and the rules decide what happens, as in the app.
final class TestPhone {
    let root = FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())")
    let photos: FilePhotoStore, backups: PhoneBackups, folder: URL
    var records = Records(), today = Day(2026, 12, 28), state = BackupMachine.State()

    init(folder: URL? = nil) throws {
        photos = FilePhotoStore(folder: root.appending(path: "phone"))
        backups = PhoneBackups(photos: photos, home: root.appending(path: "phone"), temporary: root.appending(path: "temporary"))
        self.folder = folder ?? root.appending(path: "iCloud/TailDue")
        try FileManager.default.createDirectory(at: self.folder, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    var need: BackupMachine.Need { .init(day: today, records: records) }
    var backup: Backup { Backup(of: records, made: today.date(in: .gmt)) }
    var files: [String] { get throws { try FileManager.default.subpathsOfDirectory(atPath: folder.path).sorted() } }

    func pickFolder() async throws { await send(.chosen(try await backups.remember(folder), need)) }
    func leaveApp() async { await send(.asked(need)) }

    private func send(_ event: BackupMachine.Event) async {
        let (next, effects) = BackupMachine.handle(event, in: state, newID: { UUID() })
        state = next
        for effect in effects {
            switch effect {
            case .look(let copy, let folder): if await backups.isGone(copy, with: records.photos, from: folder) { await send(.gone(copy, need)) }
            case .save(let job):
                do throws(BackupMachine.Trouble) {
                    let saved = try await backups.save(backup, for: job)
                    await send(.saved(job.id, file: saved.file, made: backup.made, folder: saved.folder, need))
                } catch {
                    await send(.notSaved(job.id, error, need))
                }
            }
        }
    }

    /// Opens a backup and puts it in place of what is here. Returns how many photos are missing.
    @discardableResult func restore(_ source: RestoreMachine.Source, _ copy: BackupName? = nil) async throws -> Int {
        let content = try await backups.open(source, copy).content.get()
        let current = backup, missing = try await backups.prepareRestore(of: content.backup, from: source, keeping: current)
        #expect(missing == content.missingPhotos)
        await backups.finishRestore(worked: true, keeping: current)
        records.apply(records.changes(to: content.backup.records))
        return missing
    }

    // MARK: Things to record

    func addPet(_ name: String, photo shade: Double? = nil, page: Double? = nil) async throws -> Pet {
        let id = UUID()
        if let shade { try await photos.keep(picture(shade), as: id, for: .pet(PhotoCrop(width: 60, height: 40))) }
        let pet = Pet(id: UUID(), name: name, kind: .dog, tint: .sky, photo: shade == nil ? nil : id, added: Date(timeIntervalSince1970: 1_798_450_860.123))
        let item = TrackedItem(id: UUID(), petID: pet.id, kind: .vaccine, name: "Rabies")
        let photo = BookletPhoto(id: UUID(), petID: pet.id, added: pet.added)
        if let page {
            try await photos.keep(picture(page), as: photo.id, for: .booklet)
            records.apply([.savePet(pet), .savePhoto(photo)])
        }
        records.apply([.savePet(pet), .saveItem(item), .saveDose(Dose(id: UUID(), itemID: item.id, given: today, nextDue: today.adding(months: 12), recorded: pet.added, photo: page == nil ? nil : photo.id))])
        return pet
    }

    private func picture(_ shade: Double) throws -> Data {
        let context = try #require(CGContext(data: nil, width: 60, height: 40, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(red: shade, green: 0.6, blue: 0.3, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 60, height: 40))
        let data = NSMutableData(), file = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(file, try #require(context.makeImage()), nil)
        try #require(CGImageDestinationFinalize(file))
        return data as Data
    }
}
