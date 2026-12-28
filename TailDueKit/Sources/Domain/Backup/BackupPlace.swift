import Foundation

/// The files behind both backup flows. Tests pass in their own.
public protocol BackupPlace: Sendable {
    /// Makes sure that the app can find the folder again.
    func remember(_ folder: URL) async throws -> BackupMachine.Folder
    /// Saves the copy of one day and reads it back.
    func save(_ backup: Backup, for job: BackupMachine.Job) async throws(BackupMachine.Trouble) -> (file: String, folder: BackupMachine.Folder)
    /// Whether the copy or one of these photos has certainly been deleted. False when that cannot be seen.
    func isGone(_ copy: BackupMachine.Copy, with photos: Set<UUID>, from folder: BackupMachine.Folder) async -> Bool
    /// One file with everything in it, photos included, for the owner to send or store.
    func makeFile(of backup: Backup) async throws -> URL
    func open(_ source: RestoreMachine.Source, _ copy: BackupName?) async -> RestoreMachine.Opened
    /// Brings the photos of `backup` to the phone, then keeps what is about to be replaced. Returns how many photos are missing.
    /// Until this has worked, the records must not change.
    func prepareRestore(of backup: Backup, from source: RestoreMachine.Source, keeping current: Backup) async throws -> Int
    /// Comes after `prepareRestore` worked, with the same `current`. If the records were not replaced after all, what an earlier restore kept is still the one to keep.
    func finishRestore(worked: Bool, keeping current: Backup) async
    /// When the kept one was made, if there is one.
    func madeBeforeRestore() async -> Date?
}
