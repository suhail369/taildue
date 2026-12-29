import Domain
@testable import Features
import Foundation

/// The app on a phone where nothing is real, so a test decides what every part of it answers.
enum MadeUp {
    nonisolated static let today = Day(2030, 6, 10)

    /// Kaju's Rabies is five days late.
    static let records: Records = {
        let kaju = Pet(id: UUID(), name: "Kaju", kind: .cat, tint: .rose, added: .distantPast), rabies = TrackedItem(id: UUID(), petID: kaju.id, kind: .vaccine, name: "Rabies")
        return Records(pets: [kaju], items: [rabies], doses: [Dose(id: UUID(), itemID: rabies.id, given: Day(2029, 6, 5), nextDue: Day(2030, 6, 5), recorded: .distantPast)])
    }()

    static func app(_ reminders: any ReminderCenter, store: OneStore = OneStore(), backups: any BackupPlace = NoBackups(), now: @escaping @Sendable () -> Date = { today.date(hour: 12, in: .gmt) }) -> AppModel {
        AppModel(openStore: { store }, drafts: NoDrafts(), photos: NoPhotos(), files: NoFiles(), backups: backups, camera: NoCamera(), reminders: reminders, preferences: FirstPreferences(),
                 clock: AppClock(now: now, timeZone: { .gmt }, newID: { UUID() }))
    }
}

/// Answers only when the test says so.
@MainActor final class SlowReminders: ReminderCenter {
    private var waiting: CheckedContinuation<ReminderPermission, Never>?
    nonisolated let limit = 64

    func permission() async -> ReminderPermission { await withCheckedContinuation { waiting = $0 } }
    func isAsked() async { while waiting == nil { await Task.yield() } }
    func answer(_ permission: ReminderPermission) {
        waiting?.resume(returning: permission)
        waiting = nil
    }

    func ask() async -> ReminderPermission { .off }
    func replaceAll(with notices: [Notice]) async {}
    func name(buttons titles: [ReminderReply.Action: String]) {}
    func listen(answer: @escaping @MainActor @Sendable (ReminderReply) async -> Void) {}
}

struct OneStore: RecordStore {
    var isFull = false

    func load() async throws -> Records { await MadeUp.records }
    func save(_ changes: [Records.Change]) async throws { if isFull { throw CocoaError(.fileWriteOutOfSpace) } }
}

struct NoDrafts: DraftStore {
    func load() -> [UUID: AddMachine.State] { [:] }
    func save(_ drafts: [UUID: AddMachine.State]) {}
    func loadVisits() -> [VisitMachine.State] { [] }
    func save(visits: [VisitMachine.State]) {}
}

struct NoPhotos: PhotoStore {
    func keep(_ picture: Data, as id: UUID, for use: PhotoUse) async throws {}
    func picture(_ id: UUID) async -> Data? { nil }
    func remove(_ id: UUID) async {}
    func removeAll(except used: Set<UUID>) async {}
}

struct NoCamera: CameraAccess {
    let isThere = false, canScan = false
    func permission() -> CameraPermission { .notAsked }
    func ask() async -> CameraPermission { .off }
}

struct NoFiles: SharedFiles {
    func write(_ file: Data, named name: String) async throws -> URL { throw CancellationError() }
    func removeAll() async {}
}

/// Nothing here has a folder, so nothing is ever copied.
struct NoBackups: BackupPlace {
    func remember(_ folder: URL) async throws -> BackupMachine.Folder { throw CancellationError() }
    func save(_ backup: Backup, for job: BackupMachine.Job) async throws(BackupMachine.Trouble) -> (file: String, folder: BackupMachine.Folder) { fatalError("There is no folder") }
    func isGone(_ copy: BackupMachine.Copy, with photos: Set<UUID>, from folder: BackupMachine.Folder) async -> Bool { false }
    func makeFile(of backup: Backup) async throws -> URL { throw CancellationError() }
    func open(_ source: RestoreMachine.Source, _ copy: BackupName?) async -> RestoreMachine.Opened { fatalError("There is nothing to open") }
    func prepareRestore(of backup: Backup, from source: RestoreMachine.Source, keeping current: Backup) async throws -> Int { throw CancellationError() }
    func finishRestore(worked: Bool, keeping current: Backup) async {}
    func madeBeforeRestore() async -> Date? { nil }
}

/// As on the first day.
struct FirstPreferences: Preferences {
    var reminderOfferAnswered: Bool { get { false } nonmutating set {} }
    var backupOfferAnswered: Bool { get { false } nonmutating set {} }
    var backup: BackupMachine.State { get { .init() } nonmutating set {} }
    var settings: AppSettings { get { .init() } nonmutating set {} }
    var language: AppLanguage? { get { nil } nonmutating set {} }
    var spoken: AppLanguage { .english }
}

/// Offers one backup to restore, and remembers how that ended.
@MainActor final class OneBackup: BackupPlace {
    let backup = Backup(of: Records(pets: [Pet(id: UUID(), name: "Loki", kind: .cat, tint: .sand, added: .distantPast)], items: [], doses: []), made: .distantPast)
    private(set) var said: [String] = []

    func remember(_ folder: URL) async throws -> BackupMachine.Folder { throw CancellationError() }
    func save(_ backup: Backup, for job: BackupMachine.Job) async throws(BackupMachine.Trouble) -> (file: String, folder: BackupMachine.Folder) { throw .unknown }
    func isGone(_ copy: BackupMachine.Copy, with photos: Set<UUID>, from folder: BackupMachine.Folder) async -> Bool { false }
    func makeFile(of backup: Backup) async throws -> URL { throw CancellationError() }
    func open(_ source: RestoreMachine.Source, _ copy: BackupName?) async -> RestoreMachine.Opened { .init(content: .success(.init(backup: backup, missingPhotos: 0))) }
    func prepareRestore(of backup: Backup, from source: RestoreMachine.Source, keeping current: Backup) async throws -> Int {
        said.append("prepared, keeping \(current.records.pets.values.map(\.name).joined())")
        return 0
    }
    func finishRestore(worked: Bool, keeping current: Backup) async { said.append("\(worked ? "worked" : "failed"), keeping \(current.records.pets.values.map(\.name).joined())") }
    func madeBeforeRestore() async -> Date? { nil }
}
