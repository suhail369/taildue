import Domain
import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// Backups as files: in the owner's folder, as one file to share, and the one kept before a restore.
public struct PhoneBackups: BackupPlace {
    let photos: FilePhotoStore
    /// The app's own folder, which nobody else sees.
    let home: URL
    let temporary: URL

    public init(photos: FilePhotoStore, home: URL, temporary: URL) { (self.photos, self.home, self.temporary) = (photos, home, temporary) }

    private var beforeRestore: URL { home.appending(path: "Before restore.zip") }
    /// What an earlier restore kept, for as long as the newer one can still fail.
    private var keptEarlier: URL { home.appending(path: "Before restore, earlier.zip") }

    // MARK: The owner's folder

    public func remember(_ folder: URL) async throws -> BackupMachine.Folder {
        try PickedFile.withAccess(to: folder) { .init(bookmark: try folder.bookmarkData(), name: folder.lastPathComponent) }
    }

    public func save(_ backup: Backup, for job: BackupMachine.Job) async throws(BackupMachine.Trouble) -> (file: String, folder: BackupMachine.Folder) {
        let time = await ExtraTime()
        let result = Result { try saveNow(backup, for: job) }
        // What changed meanwhile is saved right after this, and the phone must not stop the app between the two.
        Task {
            try? await Task.sleep(for: .seconds(1))
            await time.end()
        }
        do { return try result.get() } catch { throw .init(error) }
    }

    public func isGone(_ copy: BackupMachine.Copy, with wanted: Set<UUID>, from folder: BackupMachine.Folder) async -> Bool {
        do {
            return try inFolder(folder) { folder, _, _ in
                // A photo that is not on the phone either cannot be saved again.
                try !folder.has(copy.file) || wanted.contains { !folder.photosThere.contains($0) && photos.has($0) }
            }
        } catch {
            return BackupMachine.Trouble(error) == .folderGone
        }
    }

    private func saveNow(_ backup: Backup, for job: BackupMachine.Job) throws -> (file: String, folder: BackupMachine.Folder) {
        try inFolder(job.folder) { folder, url, isOld in
            let file = try folder.save(backup, on: job.day, replacing: job.replacing, photos: photos)
            let bookmark = isOld ? (try? url.bookmarkData()) ?? job.folder.bookmark : job.folder.bookmark
            return (file, .init(bookmark: bookmark, name: url.lastPathComponent))
        }
    }

    /// `isOld` says that the bookmark still works but has to be made again.
    private func inFolder<Result>(_ picked: BackupMachine.Folder, _ work: (BackupFolder, URL, _ isOld: Bool) throws -> Result) throws -> Result {
        var isOld = false
        guard let url = try? URL(resolvingBookmarkData: picked.bookmark, bookmarkDataIsStale: &isOld) else { throw BackupMachine.Trouble.folderGone }
        return try PickedFile.withAccess(to: url) {
            let folder = BackupFolder(url: url)
            guard folder.isThere else { throw BackupMachine.Trouble.folderGone }
            return try work(folder, url, isOld)
        }
    }

    // MARK: One file

    public func makeFile(of backup: Backup) async throws -> URL {
        let folder = temporary.appending(path: "Backup to share", directoryHint: .isDirectory)
        // The last one was handed over or is no longer wanted.
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "TailDue \(Day(backup.made, in: .autoupdatingCurrent).iso).zip")
        try BackupBundle.write(backup, photos: photos, to: file)
        return file
    }

    public func madeBeforeRestore() async -> Date? { try? kept().backup.made }

    private func kept() throws -> BackupBundle { try BackupBundle(Data(contentsOf: beforeRestore, options: .mappedIfSafe)) }

    private func picked(_ url: URL) throws -> BackupBundle { try PickedFile.withAccess(to: url) { try BackupBundle(PickedFile.read(url)) } }

    // MARK: Opening

    public func open(_ source: RestoreMachine.Source, _ copy: BackupName?) async -> RestoreMachine.Opened {
        switch source {
        case .folder(let url):
            return PickedFile.withAccess(to: url) {
                let folder = BackupFolder(url: url)
                guard let copies = try? folder.copies() else { return .init(content: .failure(.cannotOpen)) }
                guard let copy = copy ?? copies.first else { return .init(content: .failure(.noCopies)) }
                return .init(copies: copies, copy: copy, content: content { (try Backup(file: folder.file(copy)), folder.photosThere) })
            }
        case .file(let url): return .init(content: content { let file = try picked(url); return (file.backup, file.photosThere) })
        case .beforeRestore: return .init(content: content { let file = try kept(); return (file.backup, file.photosThere) })
        }
    }

    private func content(_ read: () throws -> (Backup, photos: Set<UUID>)) -> Result<RestoreMachine.Content, RestoreMachine.Trouble> {
        do {
            let (backup, there) = try read()
            return .success(.init(backup: backup, missingPhotos: backup.photos.subtracting(there).count { !photos.has($0) }))
        } catch Backup.Problem.notABackup {
            return .failure(.notABackup)
        } catch Backup.Problem.tooNew {
            return .failure(.tooNew)
        } catch Backup.Problem.damaged {
            return .failure(.damaged)
        } catch {
            return .failure(.cannotOpen)
        }
    }

    // MARK: Restoring

    /// Photos come first, because the backup being restored can be the very file that is written over after that.
    public func prepareRestore(of backup: Backup, from source: RestoreMachine.Source, keeping current: Backup) async throws -> Int {
        let missing = try bringPhotos(of: backup, from: source)
        // A new phone has nothing to keep.
        if !current.records.isEmpty {
            try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
            try? FileManager.default.removeItem(at: keptEarlier)
            if FileManager.default.fileExists(atPath: beforeRestore.path) { try FileManager.default.copyItem(at: beforeRestore, to: keptEarlier) }
            try BackupBundle.write(current, photos: photos, to: beforeRestore)
        }
        return missing
    }

    public func finishRestore(worked: Bool, keeping current: Backup) async {
        guard !current.records.isEmpty else { return }
        if worked { try? FileManager.default.removeItem(at: keptEarlier) }
        // The phone still has what was kept just now, but nothing else has what was kept before that.
        else if FileManager.default.fileExists(atPath: keptEarlier.path) { _ = try? FileManager.default.replaceItemAt(beforeRestore, withItemAt: keptEarlier) }
        else { try? FileManager.default.removeItem(at: beforeRestore) }
    }

    private func bringPhotos(of backup: Backup, from source: RestoreMachine.Source) throws -> Int {
        let wanted = backup.photos.filter { !photos.has($0) }
        guard !wanted.isEmpty else { return 0 }
        switch source {
        case .folder(let url): return try PickedFile.withAccess(to: url) { try bring(wanted, BackupFolder(url: url).photo) }
        case .file(let url): return try bring(wanted, picked(url).photo)
        case .beforeRestore: return try bring(wanted, kept().photo)
        }
    }

    /// Returns how many could not be brought back. Only a phone without room stops everything.
    private func bring(_ wanted: Set<UUID>, _ photo: (UUID) -> Data?) throws -> Int {
        try wanted.count { id in
            guard let photo = photo(id) else { return true }
            do { try photos.bringBack(photo, as: id) } catch FilePhotoStore.Problem.notAPicture { return true }
            return false
        }
    }
}

extension BackupMachine.Trouble {
    init(_ error: any Error) {
        if let trouble = error as? Self { self = trouble; return }
        var codes: [(String, Int)] = [], next: NSError? = error as NSError
        while let error = next {
            codes.append((error.domain, error.code))
            next = error.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        func has(_ domain: String, _ wanted: [Int]) -> Bool { codes.contains { $0.0 == domain && wanted.contains($0.1) } }
        // The last one is a full iCloud Drive.
        if has(NSCocoaErrorDomain, [NSFileWriteOutOfSpaceError]) || has(NSPOSIXErrorDomain, [Int(ENOSPC), Int(EDQUOT)]) || has("NSFileProviderErrorDomain", [-1003]) {
            self = .noRoom
        } else if has(NSCocoaErrorDomain, [NSFileNoSuchFileError, NSFileReadNoSuchFileError, NSFileReadNoPermissionError, NSFileWriteNoPermissionError]) {
            self = .folderGone
        } else {
            self = .unknown
        }
    }
}

/// The copy is saved while the owner is already leaving the app, so the phone is asked for a little more time.
@MainActor private final class ExtraTime {
    #if canImport(UIKit)
    private var id = UIBackgroundTaskIdentifier.invalid

    init() { id = UIApplication.shared.beginBackgroundTask { [weak self] in self?.end() } }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
    #else
    init() {}
    func end() {}
    #endif
}
