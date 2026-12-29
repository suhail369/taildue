import Domain
import Foundation
import Observation

/// What every screen shares: the records, today, and whether reminders are on.
@Observable public final class AppModel {
    enum Phase: Equatable { case loading, ready, failed }
    enum Place { case due, pets, vets, settings }

    private(set) var phase = Phase.loading
    private(set) var records = Records()
    private(set) var list: DueList
    /// Pets that one visit could cover, said on the due list.
    private(set) var trip: SharedTrip?
    private(set) var today: Day
    /// Nil until the phone has answered, which takes seconds when it was just started. Until then nothing says that reminders are off.
    private(set) var permission: ReminderPermission?
    private(set) var settings: AppSettings
    /// Nil follows the phone.
    private(set) var language: AppLanguage?
    /// The next one the phone will show. Nil while reminders are off, and when nothing has a date.
    private(set) var nextReminder: PlannedReminder?
    private(set) var drafts: [UUID: AddMachine.State] = [:]
    private(set) var visits: [VisitMachine.State] = []
    /// The tab in front.
    var place = Place.due
    /// The adding or recording flow that is open, if any.
    var adding: AddModel?
    /// The visit that is being recorded, if any.
    var visit: VisitModel?
    /// The sheet about something due, if it is open.
    var booking: BookingModel?
    /// The form for a pet's city licence, if it is open.
    var licence: FormModel<LicenceDraft>?
    /// What was just saved or removed, with a way back.
    var toast: Toast?
    /// The page in front, if it shows the toast itself.
    var toastPage: UUID?
    /// Opens when what is on the screen now has closed. Two things never open at once.
    @ObservationIgnored private var next: (() -> Void)?
    /// Sheets that a page opens by itself, such as a form.
    @ObservationIgnored private var held: Set<UUID> = []

    let clock: AppClock
    let photos: PhotoAlbum
    let files: any SharedFiles
    let camera: any CameraAccess
    @ObservationIgnored private(set) lazy var backup = BackupModel(app: self, place: backupPlace, preferences: preferences)
    @ObservationIgnored private let backupPlace: any BackupPlace
    @ObservationIgnored private let openStore: () async throws -> any RecordStore
    @ObservationIgnored private var store: (any RecordStore)?
    @ObservationIgnored private let draftStore: any DraftStore
    @ObservationIgnored private let reminders: any ReminderCenter
    @ObservationIgnored private let preferences: any Preferences
    @ObservationIgnored private var scheduling: Task<Void, Never>?
    @ObservationIgnored private var opening: Task<Void, Never>?

    public init(openStore: @escaping () async throws -> any RecordStore, drafts: any DraftStore, photos: any PhotoStore, files: any SharedFiles, backups: any BackupPlace, camera: any CameraAccess, reminders: any ReminderCenter, preferences: any Preferences, clock: AppClock) {
        (self.openStore, draftStore, self.files, backupPlace, self.camera, self.reminders, self.preferences, self.clock) = (openStore, drafts, files, backups, camera, reminders, preferences, clock)
        self.photos = PhotoAlbum(store: photos)
        (settings, language) = (preferences.settings, preferences.language)
        Speech.now.use(preferences.spoken)
        today = clock.today
        list = DueList(Records(), today: clock.today)
        reminders.name(buttons: ReminderReply.titles)
        reminders.listen { [weak self] in await self?.answer($0) }
    }

    // MARK: Opening

    /// A reminder's button and the first screen can both ask for this at the same moment.
    func open() async {
        guard phase != .ready else { return }
        let opening = opening ?? Task { await load() }
        self.opening = opening
        await opening.value
        self.opening = nil
    }

    private func load() async {
        phase = .loading
        do {
            let store = if let store { store } else { try await openStore() }
            self.store = store
            records = try await store.load()
            (drafts, visits) = (draftStore.load(), draftStore.loadVisits())
            // Before the first screen, so a pet never shows its animal for a moment and then its photo.
            await photos.open(records)
            await files.removeAll()
            // Before the first screen, or it says that nothing is due for as long as the phone takes to answer.
            look()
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
        look()
        permission = await reminders.permission()
        update()
    }

    // MARK: Changing

    /// A photo that nothing uses any more is deleted at once, or when the app opens again if Undo may still need it.
    func save(_ changes: [Records.Change], keepingPhotos: Bool = false) async throws {
        guard let store else { throw CancellationError() }
        try await store.save(changes)
        let old = records.photos
        records.apply(changes)
        if !keepingPhotos { for photo in old.subtracting(records.photos) { await photos.remove(photo) } }
        for case .deletePet(let id) in changes { keep(nil, for: id) }
        // Undo would take back something that this may have changed again.
        toast = nil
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
        look()
        schedule()
    }

    /// What is due today, for the screens.
    private func look() {
        today = clock.today
        list = DueList(records, today: today)
        trip = list.sharedTrip(records, today: today, within: settings.trip.days)
    }

    /// Counts at once, for the due list and for every reminder that is still to come.
    func change(_ change: (inout AppSettings) -> Void) {
        let old = settings
        change(&settings)
        guard settings != old else { return }
        preferences.settings = settings
        if phase == .ready { update() }
    }

    /// Counts at once, also for the words of every reminder that is still to come.
    func speak(_ language: AppLanguage?) {
        guard language != self.language else { return }
        preferences.language = language
        self.language = language
        Speech.now.use(preferences.spoken)
        reminders.name(buttons: ReminderReply.titles)
        if phase == .ready { update() }
    }

    func keep(_ draft: AddMachine.State?, for pet: UUID) {
        drafts[pet] = draft
        draftStore.save(drafts)
    }

    func keep(_ draft: VisitMachine.State) {
        if let index = visits.firstIndex(where: { $0.id == draft.id }) { visits[index] = draft } else { visits.append(draft) }
        draftStore.save(visits: visits)
    }

    func dropVisit(_ id: UUID) {
        guard visits.contains(where: { $0.id == id }) else { return }
        visits.removeAll { $0.id == id }
        draftStore.save(visits: visits)
    }

    // MARK: Reminders

    var remindersAreOff: Bool { permission == .notAsked || permission == .off }

    /// Something has a date, but the phone will stay silent.
    var remindersAreMissing: Bool { remindersAreOff && list.entries.contains { $0.next != nil } }

    var shouldOfferReminders: Bool { permission == .notAsked && !preferences.reminderOfferAnswered }

    func answerOffer(turnOn: Bool) async {
        preferences.reminderOfferAnswered = true
        guard turnOn else { return }
        permission = await reminders.ask()
        schedule()
    }

    private func schedule() {
        guard permission == .on else { return nextReminder = nil }
        let plan = ReminderPlan(list, earliest: firstReminderDay, settings: settings.reminders, limit: reminders.limit)
        nextReminder = plan.reminders.first { !$0.isLast }
        let notices = plan.reminders.map { $0.notice(hour: plan.hour, picture: photos.file) }
        // One after another, so an older plan can never overwrite a newer one.
        scheduling = Task { [scheduling, reminders] in
            await scheduling?.value
            await reminders.replaceAll(with: notices)
        }
    }

    /// Today, or tomorrow when today's reminder hour has passed.
    var firstReminderDay: Day {
        clock.now() >= today.date(hour: settings.reminders.hour, in: clock.timeZone()) ? today.adding(days: 1) : today
    }

    /// The phone has the newest reminders. Matters when it woke the app only for a button on one.
    func finishScheduling() async { await scheduling?.value }

    var usualHour: String { ReminderSettings.words(for: settings.reminders.hour) }

    /// What weights are typed and shown in.
    var unit: WeightUnit { settings.unit ?? .ofThisPhone }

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

    // MARK: One screen at a time

    private var isBusy: Bool { adding != nil || visit != nil || booking != nil || licence != nil || backup.page != nil || !held.isEmpty }

    /// At once, or when the screen that is open now has closed.
    func openNext(_ open: @escaping () -> Void) {
        if isBusy { next = open } else { open() }
    }

    func hold(_ sheet: UUID, _ isOpen: Bool) {
        if isOpen { held.insert(sheet) } else if held.remove(sheet) != nil { screenClosed() }
    }

    func screenClosed() {
        guard !isBusy, let open = next else { return }
        next = nil
        open()
    }
}
