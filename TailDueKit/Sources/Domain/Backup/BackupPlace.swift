import Foundation

/// The files behind both backup flows. Tests pass in their own.
public protocol BackupPlace: Sendable {
    /// Makes sure that the app can find the folder again.
    func remember(_ folder: URL) async throws -> BackupMachine.Folder
    /// Saves the copy of one day and reads it back.
    func save(_ backup: Backup, for job: BackupMachine.Job) async throws(BackupMachine.Trouble) -> (file: String, folder: BackupMachine.Folder)
    /// One file with everything in it, photos included, for the owner to send or store.
    func makeFile(of backup: Backup) async throws -> URL
    func open(_ source: RestoreMachine.Source, _ copy: BackupName?) async -> RestoreMachine.Opened
    /// Brings the photos of an opened backup to the phone and returns how many are missing. Photos already here stay as they are.
    func bringPhotos(of backup: Backup, from source: RestoreMachine.Source, _ copy: BackupName?) async throws -> Int
    /// Keeps what a restore is about to replace.
    func keepBeforeRestore(_ backup: Backup) async throws
    /// When the kept one was made, if there is one.
    func madeBeforeRestore() async -> Date?
}
