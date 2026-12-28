import Domain
import Foundation

/// One file with everything in it: the records, and the photos when it is a zip. A single day's file from the folder is read too.
struct BackupBundle {
    private static let records = "TailDue.json", photos = "photos/"

    let backup: Backup
    private let zip: Zip.Reader?

    init(_ file: Data) throws(Backup.Problem) {
        guard Zip.isZip(file) else {
            (backup, zip) = (try Backup(file: file), nil)
            return
        }
        guard let reader = try? Zip.Reader(file) else { throw .damaged }
        guard reader.names.contains(BackupBundle.records) else { throw .notABackup }
        guard let content = try? reader.content(BackupBundle.records) else { throw .damaged }
        (backup, zip) = (try Backup(file: content), reader)
    }

    var photosThere: Set<UUID> {
        Set((zip?.names ?? []).filter { $0.hasPrefix(BackupBundle.photos) }.compactMap { FilePhotoStore.id(String($0.dropFirst(BackupBundle.photos.count))) })
    }

    func photo(_ id: UUID) -> Data? { try? zip?.content(BackupBundle.photos + FilePhotoStore.name(id)) }

    /// Writes the file and reads it back before it takes the place of an older one.
    static func write(_ backup: Backup, photos: FilePhotoStore, to file: URL) throws {
        let draft = file.deletingLastPathComponent().appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: draft) }
        var zip = try Zip.Writer(draft), added: Set<UUID> = []
        try zip.add(records, try backup.file())
        for id in backup.photos.sorted(by: { $0.uuidString < $1.uuidString }) {
            guard let photo = photos.data(id) else { continue }
            try zip.add(BackupBundle.photos + FilePhotoStore.name(id), photo)
            added.insert(id)
        }
        try zip.finish()
        let written = try BackupBundle(Data(contentsOf: draft, options: .mappedIfSafe))
        guard written.backup.records.fingerprint == backup.records.fingerprint, added.allSatisfy({ written.photo($0) != nil }) else { throw CocoaError(.fileWriteUnknown) }
        _ = try FileManager.default.replaceItemAt(file, withItemAt: draft)
    }
}
