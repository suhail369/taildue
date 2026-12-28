import Domain
import Foundation

/// The folder the owner picked: one records file for each day, and every photo once.
struct BackupFolder {
    let url: URL

    private var photoFolder: URL { url.appending(path: "TailDue photos", directoryHint: .isDirectory) }

    /// A deleted folder can still be reached for a while, and copies in there would soon be gone.
    var isThere: Bool {
        var isFolder: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder) && isFolder.boolValue && !url.pathComponents.contains(".Trash")
    }

    func has(_ file: String) throws -> Bool { try PickedFile.names(in: url).contains(file) }

    // MARK: Saving

    func save(_ backup: Backup, on day: Day, replacing last: String?, photos: FilePhotoStore) throws -> String {
        let taken = try PickedFile.names(in: url)
        // Photos go first, so a records file never names one that is not there yet.
        try add(backup.photos, from: photos)
        let name = BackupName.next(on: day, replacing: last, taken: taken).file
        try PickedFile.write(try backup.file(), to: url.appending(path: name))
        // The copy is safe by now, so failing to tidy up is not worth a warning.
        for old in BackupName.tooOld(in: taken.union([name])) { try? FileManager.default.removeItem(at: url.appending(path: old.file)) }
        try? removeUnusedPhotos()
        return name
    }

    private func add(_ ids: Set<UUID>, from photos: FilePhotoStore) throws {
        let missing = ids.subtracting(photosThere)
        guard !missing.isEmpty else { return }
        try FileManager.default.createDirectory(at: photoFolder, withIntermediateDirectories: true)
        for id in missing {
            // One that is not on the phone either cannot be saved. The pet then shows its animal, here and after a restore.
            if let photo = photos.data(id) { try PickedFile.write(photo, to: file(id)) }
        }
    }

    /// Removes photos that no file in the folder names, whatever the owner called that file. If one cannot be read, every photo stays.
    private func removeUnusedPhotos() throws {
        var unused = photosThere
        guard !unused.isEmpty else { return }
        for name in try PickedFile.names(in: url) where name.hasSuffix(".json") {
            let file = url.appending(path: name)
            // One that is only in iCloud is not downloaded for this.
            guard PickedFile.isOnPhone(file) else { return }
            let text = try PickedFile.read(file)
            unused = unused.filter { text.range(of: Data($0.uuidString.utf8)) == nil }
        }
        for id in unused { try? FileManager.default.removeItem(at: file(id)) }
    }

    // MARK: Restoring

    /// Newest first.
    func copies() throws -> [BackupName] { try PickedFile.names(in: url).compactMap(BackupName.init(file:)).sorted(by: >) }

    func file(_ copy: BackupName) throws -> Data { try PickedFile.read(url.appending(path: copy.file)) }

    var photosThere: Set<UUID> { Set(((try? PickedFile.names(in: photoFolder)) ?? []).compactMap(FilePhotoStore.id)) }

    func photo(_ id: UUID) -> Data? { try? PickedFile.read(file(id)) }

    private func file(_ id: UUID) -> URL { photoFolder.appending(path: FilePhotoStore.name(id)) }
}
