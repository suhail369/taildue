import Domain
import Foundation
import Observation

/// What every screen shares: the records, today, and whether reminders are on.
@Observable public final class AppModel {
    enum Phase: Equatable { case loading, ready, failed }
    enum Place { case due, pets }

    private(set) var phase = Phase.loading
    private(set) var records = Records()
    private(set) var list: DueList
    private(set) var today: Day
    private(set) var permission = ReminderPermission.notAsked
    private(set) var drafts: [UUID: AddMachine.State] = [:]
    /// The tab in front.
    var place = Place.due
    /// The adding or recording flow that is open, if any.
    var adding: AddModel?

    let clock: AppClock
    let photos: PhotoAlbum
    @ObservationIgnored private(set) lazy var backup = BackupModel(app: self, place: backupPlace, preferences: preferences)
    @ObservationIgnored private let backupPlace: any BackupPlace
    @ObservationIgnored private let openStore: () throws -> any RecordStore
    @ObservationIgnored private var store: (any RecordStore)?
    @ObservationIgnored private let draftStore: any DraftStore
    @ObservationIgnored private let reminders: any ReminderCenter
    @ObservationIgnored private let preferences: any Preferences
    @ObservationIgnored private var scheduling: Task<Void, Never>?

    public init(openStore: @escaping () throws -> any RecordStore, drafts: any DraftStore, photos: any PhotoStore, backups: any BackupPlace, reminders: any ReminderCenter, preferences: any Preferences, clock: AppClock) {
        (self.openStore, draftStore, backupPlace, self.reminders, self.preferences, self.clock) = (openStore, drafts, backups, reminders, preferences, clock)
        self.photos = PhotoAlbum(store: photos)
        today = clock.today
        list = DueList(Records(), today: clock.today)
    }

    // MARK: Opening

    func open() async {
        phase = .loading
        do {
            let store = try self.store ?? openStore()
            self.store = store
            records = try await store.load()
            drafts = draftStore.load()
            // Before the first screen, so a pet never shows its animal for a moment and then its photo.
            await photos.open(records)
            phase = .ready
            await refresh()
            backup.copyIfNeeded()
        } catch {
            phase = .failed
        }
    }

    /// A new day, a new time zone or a changed permission can each change what is due and which reminders should exist.
    func refresh() async {
        guard phase == .ready else { return }
        permission = await reminders.permission()
        update()
    }

    // MARK: Changing

    func save(_ changes: [Records.Change]) async throws {
        guard let store else { throw CancellationError() }
        try await store.save(changes)
        let old = records.photos
        records.apply(changes)
        for photo in old.subtracting(records.photos) { await photos.remove(photo) }
        for case .deletePet(let id) in changes { keep(nil, for: id) }
        update()
    }

    /// A backup takes the place of everything. Its photos are on the phone already.
    func replaceAll(with new: Records) async throws {
        guard let store else { throw CancellationError() }
        let changes = records.changes(to: new)
        try await store.save(changes)
        records.apply(changes)
        // Something half added goes on if its pet is still there.
        drafts = drafts.filter { records.pets[$0.key]?.archived == nil && records.pets[$0.key] != nil }
        draftStore.save(drafts)
        await photos.open(records)
        update()
    }

    private func update() {
        today = clock.today
        list = DueList(records, today: today)
        schedule()
    }

    func keep(_ draft: AddMachine.State?, for pet: UUID) {
        drafts[pet] = draft
        draftStore.save(drafts)
    }

    // MARK: Reminders

    /// Something has a date, but the phone will stay silent.
    var remindersAreMissing: Bool { permission != .on && list.entries.contains { $0.next != nil } }

    var shouldOfferReminders: Bool { permission == .notAsked && !preferences.reminderOfferAnswered }

    func answerOffer(turnOn: Bool) async {
        preferences.reminderOfferAnswered = true
        guard turnOn else { return }
        permission = await reminders.ask()
        schedule()
    }

    private func schedule() {
        guard permission == .on else { return }
        let settings = ReminderSettings()
        let hourHasPassed = clock.now() >= today.date(hour: settings.hour, in: clock.timeZone())
        let plan = ReminderPlan(list, earliest: hourHasPassed ? today.adding(days: 1) : today, settings: settings, limit: reminders.limit)
        let notices = plan.reminders.map { $0.notice(hour: plan.hour, picture: photos.file) }
        // One after another, so an older plan can never overwrite a newer one.
        scheduling = Task { [scheduling, reminders] in
            await scheduling?.value
            await reminders.replaceAll(with: notices)
        }
    }

    // MARK: Opening the adding flow

    func addPet() {
        let used = Set(records.pets.values.filter { $0.archived == nil }.map(\.tint))
        let tint = PetTint.ready.first { !used.contains($0) } ?? PetTint.ready[records.pets.count % PetTint.ready.count]
        adding = AddModel(AddMachine.newPet(id: clock.newID(), tint: tint), app: self)
    }

    func addSticker(for pet: Pet) {
        let start = drafts[pet.id].map { AddMachine.resume($0, pet: pet, today: today, records: records) } ?? AddMachine.newSticker(for: pet)
        adding = AddModel(start, app: self)
    }

    /// Goes on with something half added only if it came from the same photo.
    func addDose(from photo: BookletPhoto) {
        guard let pet = records.pets[photo.petID] else { return }
        if drafts[pet.id]?.page == photo.id { addSticker(for: pet) } else { adding = AddModel(AddMachine.newSticker(for: pet, page: photo.id), app: self) }
    }

    func setDate(of item: TrackedItem, for pet: Pet) {
        adding = AddModel(AddMachine.nextDate(of: item, for: pet), app: self)
    }

    func record(_ item: TrackedItem, for pet: Pet) {
        adding = AddModel(AddMachine.record(item, for: pet, today: today), app: self)
    }
}
