import Domain
import Foundation
import Observation

/// Carries out what `BackupMachine` and `RestoreMachine` decide.
@Observable public final class BackupModel {
    enum Page: String, Identifiable {
        case overview, restore
        var id: String { rawValue }
    }

    private(set) var copies: BackupMachine.State
    private(set) var restore = RestoreMachine.State()
    private(set) var file = SharedBackup()
    /// When the records were kept that the last restore replaced.
    private(set) var keptBeforeRestore: Date?
    private(set) var isOfferAnswered: Bool
    /// The page that is open over the app, if any.
    var page: Page? { didSet { if page == nil { restore = .init() } } }

    @ObservationIgnored private unowned let app: AppModel
    @ObservationIgnored private let place: any BackupPlace
    @ObservationIgnored private let preferences: any Preferences

    init(app: AppModel, place: any BackupPlace, preferences: any Preferences) {
        (self.app, self.place, self.preferences) = (app, place, preferences)
        (copies, isOfferAnswered) = (preferences.backup, preferences.backupOfferAnswered)
    }

    private var need: BackupMachine.Need { .init(day: app.clock.today, records: app.records) }
    private var backup: Backup { Backup(of: app.records, made: app.clock.now()) }

    // MARK: Copies in a folder

    /// The app is opened, is left, or the owner asks for it.
    func copyIfNeeded() { if app.phase == .ready { send(.asked(need)) } }

    func choose(_ folder: URL) {
        Task {
            guard let folder = try? await place.remember(folder) else { return send(.notChosen) }
            answerOffer()
            send(.chosen(folder, need))
        }
    }

    func turnOff() { send(.turnedOff) }

    private func send(_ event: BackupMachine.Event) {
        let (next, effects) = BackupMachine.handle(event, in: copies, newID: app.clock.newID)
        if next != copies { (copies, preferences.backup) = (next, next) }
        for effect in effects {
            switch effect {
            case .save(let job): save(backup, for: job)
            case .look(let copy, let folder): Task { if await place.isGone(copy, with: app.records.photos, from: folder) { send(.gone(copy, need)) } }
            }
        }
    }

    private func save(_ backup: Backup, for job: BackupMachine.Job) {
        Task {
            do throws(BackupMachine.Trouble) {
                let saved = try await place.save(backup, for: job)
                send(.saved(job.id, file: saved.file, made: backup.made, folder: saved.folder, need))
            } catch {
                send(.notSaved(job.id, error, need))
            }
        }
    }

    // MARK: The offer

    /// A copy that failed, once no other one is on its way.
    var hasTrouble: Bool { copies.trouble != nil && copies.trouble != .notUsable && !copies.isSaving }

    /// Once, when there is something to lose and no other question is open.
    var shouldOffer: Bool { !isOfferAnswered && copies.folder == nil && !app.records.doses.isEmpty && !app.shouldOfferReminders }

    func answerOffer() { (isOfferAnswered, preferences.backupOfferAnswered) = (true, true) }

    // MARK: One file

    func makeFile() {
        let request = app.clock.newID(), backup = backup
        guard file.handle(.asked(request: request)) else { return }
        Task {
            let made = try? await place.makeFile(of: backup)
            _ = file.handle(made.map { .made($0, request: request) } ?? .notMade(request: request))
        }
    }

    func fileWasHandedOver() { _ = file.handle(.handedOver) }

    // MARK: Restoring

    func findKept() async { keptBeforeRestore = await place.madeBeforeRestore() }

    func send(_ event: RestoreMachine.Event) {
        let (next, effects) = RestoreMachine.handle(event, in: restore, newID: app.clock.newID)
        restore = next
        for effect in effects {
            switch effect {
            case .open(let source, let copy, let request): Task { send(.opened(request, await place.open(source, copy))) }
            case .replace(let source, let backup, let request): Task { await replace(with: backup, from: source, request: request) }
            }
        }
    }

    private func replace(with new: Backup, from source: RestoreMachine.Source, request: UUID) async {
        send(BackupMachine.Event.restoring)
        let current = backup
        do {
            let missingPhotos = try await place.prepareRestore(of: new, from: source, keeping: current)
            do { try await app.replaceAll(with: new.records) } catch {
                await place.finishRestore(worked: false, keeping: current)
                throw error
            }
            await place.finishRestore(worked: true, keeping: current)
            send(.replaced(request, missingPhotos: missingPhotos))
            // On a new phone, copies go on in the folder they came from.
            if case .folder(let folder) = source, copies.folder == nil { choose(folder) }
        } catch {
            send(.notReplaced(request))
        }
        send(.restored(need))
        await findKept()
    }
}
