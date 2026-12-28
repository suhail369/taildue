import Domain
import Foundation

/// A made-up phone with two folders. Files, answers and failures come in any order, and the app can be closed at any moment.
struct BackupWorld {
    enum Waiting {
        case save(BackupMachine.Job, Backup)
        case look(BackupMachine.Copy, Data)
        case open(RestoreMachine.Source, BackupName?, UUID)
        case replace(RestoreMachine.Source, Backup, UUID)
    }

    /// What must never disappear: a file with records that a restore replaced.
    struct Promise { let folder: Data, file: String, records: Records }

    static let folders = [Data("A".utf8), Data("B".utf8)]

    var random: Seeded
    var records = Records()
    var today = Day(2026, 12, 28)
    var backup = BackupMachine.State()
    var restore = RestoreMachine.State()
    var beforeRestore: Records?
    var files: [Data: [String: Backup]] = [folders[0]: [:], folders[1]: [:]]
    var waiting: [Waiting] = []
    var promises: [Promise] = []
    /// Copies that were still being saved when a restore replaced what they hold.
    var promised: Set<UUID> = []
    /// The folder the owner picked last.
    var picked: Data?
    var broken: [String] = []

    /// Half of the phones are in use already, with a folder and a first copy.
    init(seed: Int) {
        random = Seeded(seed)
        guard chance(2) else { return }
        records.apply([ReminderTests.change(to: records, today: today, using: &random)])
        choose(BackupWorld.folders[0])
        answerOne(fails: false)
    }

    mutating func chance(_ one: Int) -> Bool { Int.random(in: 0..<one, using: &random) == 0 }
    var need: BackupMachine.Need { .init(day: today, records: records) }

    mutating func send(_ event: BackupMachine.Event) {
        let (next, effects) = BackupMachine.handle(event, in: backup, newID: { UUID() })
        backup = next
        for effect in effects {
            switch effect {
            case .save(let job): waiting.append(.save(job, Backup(of: records, made: today.date(in: .gmt))))
            case .look(let copy, let folder): waiting.append(.look(copy, folder.bookmark))
            }
        }
        if waiting.count(where: { if case .save = $0 { true } else { false } }) > 1 { broken.append("two copies at once") }
    }

    mutating func send(_ event: RestoreMachine.Event) {
        let old = restore, before = records
        let (next, effects) = RestoreMachine.handle(event, in: restore, newID: { UUID() })
        restore = next
        for effect in effects {
            switch effect {
            case .open(let source, let copy, let id): waiting.append(.open(source, copy, id))
            case .replace(let source, let backup, let id):
                if old.content?.backup != backup { broken.append("restored something else than was shown") }
                waiting.append(.replace(source, backup, id))
                send(BackupMachine.Event.restoring)
            }
        }
        if records != before { broken.append("looking at a backup changed the records") }
    }

    // MARK: What the owner does

    mutating func live() {
        // Restores are where records can be lost, so the owner of this phone finishes most of them.
        if restore.content != nil, restore.step == .found, chance(2) { return send(.replace) }
        switch Int.random(in: 0..<21, using: &random) {
        // The adding flow cannot be opened while the restore screen is replacing.
        case 0...4: if !restore.isReplacing { records.apply([ReminderTests.change(to: records, today: today, using: &random)]) }
        case 5, 6, 7: send(.asked(need))
        case 8: choose(BackupWorld.folders.randomElement(using: &random)!)
        case 9: if chance(3) { picked = nil; send(.turnedOff) } else { send(.notChosen) }
        case 10: today = today.adding(days: Int.random(in: 1...3, using: &random))
        case 11: closeAndOpen()
        case 12, 13: send(.picked(chance(3) ? .beforeRestore : .folder(URL(filePath: "/\(chance(2) ? "A" : "B")"))))
        case 14: if let copy = restore.copies.randomElement(using: &random) { send(.pickedCopy(copy)) }
        case 15: send(.replace)
        case 16: send(.back)
        case 17: deleteFiles()
        default: answerOne()
        }
    }

    /// The owner tidies up in the Files app, and the app does not hear about it.
    private mutating func deleteFiles() {
        let folder = BackupWorld.folders.randomElement(using: &random)!, all = chance(2)
        for file in files[folder]!.keys.sorted() where all || chance(2) {
            files[folder]![file] = nil
            promises.removeAll { $0.folder == folder && $0.file == file }
        }
    }

    /// Whatever was being done may just have made it, without the app hearing about it.
    mutating func closeAndOpen() {
        for work in waiting where chance(2) {
            switch work {
            case .save(let job, let copy): _ = write(copy, for: job)
            case .replace(_, let backup, _): replace(with: backup)
            case .open, .look: break
            }
        }
        waiting = []
        restore = .init()
        backup = try! JSONDecoder().decode(BackupMachine.State.self, from: JSONEncoder().encode(backup))
        send(.asked(need))
    }

    // MARK: What the phone answers

    mutating func answerOne(fails: Bool? = nil) {
        guard let index = waiting.indices.randomElement(using: &random) else { return }
        let work = waiting.remove(at: index), fails = fails ?? chance(4)
        switch work {
        case .save(let job, let copy):
            send(fails ? .notSaved(job.id, .noRoom, need) : .saved(job.id, file: write(copy, for: job), made: copy.made, folder: job.folder, need))
        // Without a clear answer the copy counts as still there.
        case .look(let copy, let folder): if !fails, files[folder]![copy.file] == nil { send(.gone(copy, need)) }
        case .open(let source, let copy, let id): send(.opened(id, fails ? .init(content: .failure(.cannotOpen)) : open(source, copy)))
        case .replace(let source, let backup, let id):
            if fails {
                send(.notReplaced(id))
                return send(.restored(need))
            }
            replace(with: backup)
            send(.replaced(id, missingPhotos: 0))
            send(.restored(need))
            // On a new phone, copies go on in the folder they came from.
            if case .folder(let url) = source, self.backup.folder == nil { choose(Data(url.lastPathComponent.utf8)) }
        }
    }

    private mutating func choose(_ folder: Data) {
        picked = folder
        send(.chosen(.init(bookmark: folder, name: "Safe"), need))
    }

    private mutating func write(_ copy: Backup, for job: BackupMachine.Job) -> String {
        if copy.records.isEmpty { broken.append("an empty copy") }
        let folder = job.folder.bookmark, name = BackupName.next(on: job.day, replacing: job.replacing, taken: Set(files[folder]!.keys))
        files[folder]![name.file] = copy
        if promised.contains(job.id) { promises.append(Promise(folder: folder, file: name.file, records: copy.records)) }
        for old in BackupName.tooOld(in: Set(files[folder]!.keys)) {
            files[folder]![old.file] = nil
            promises.removeAll { $0.folder == folder && $0.file == old.file }
        }
        return name.file
    }

    private func open(_ source: RestoreMachine.Source, _ copy: BackupName?) -> RestoreMachine.Opened {
        guard case .folder(let url) = source else {
            return .init(content: beforeRestore.map { .success(.init(backup: Backup(of: $0, made: .distantPast), missingPhotos: 0)) } ?? .failure(.noCopies))
        }
        let there = files[Data(url.lastPathComponent.utf8)]!, copies = there.keys.compactMap(BackupName.init(file:)).sorted(by: >)
        guard let copy = copy ?? copies.first, let backup = there[copy.file] else { return .init(copies: copies, content: .failure(.noCopies)) }
        return .init(copies: copies, copy: copy, content: .success(.init(backup: backup, missingPhotos: 0)))
    }

    private mutating func replace(with new: Backup) {
        if !records.isEmpty { beforeRestore = records }
        // The copy in the folder that is as new as the phone was. From now on it is the only one of these records there.
        if let folder = backup.folder?.bookmark, let last = backup.last, let copy = files[folder]![last.file], copy.records == records {
            promises.append(Promise(folder: folder, file: last.file, records: records))
        }
        for case .save(let job, let copy) in waiting where copy.records == records { promised.insert(job.id) }
        records.apply(records.changes(to: new.records))
        if records != new.records { broken.append("not the same records after a restore") }
        if new.records.isEmpty { broken.append("a restore that only deletes") }
    }

    // MARK: What must hold

    mutating func check() -> [String] {
        if backup.folder?.bookmark != picked { broken.append("not the folder the owner picked") }
        for promise in promises where files[promise.folder]![promise.file]?.records != promise.records { broken.append("a copy from before a restore was written over") }
        return broken
    }

    /// Everything works again and the owner opens the app once.
    mutating func settle() -> [String] {
        while !waiting.isEmpty { answerOne(fails: false) }
        send(.asked(need))
        while !waiting.isEmpty { answerOne(fails: false) }
        if let folder = backup.folder, !records.isEmpty {
            if backup.trouble != nil { broken.append("a problem that is over is still shown") }
            if let last = backup.last { if files[folder.bookmark]![last.file]?.records != records { broken.append("the last copy is not what the phone holds") } } else { broken.append("no copy") }
        }
        return check()
    }
}
