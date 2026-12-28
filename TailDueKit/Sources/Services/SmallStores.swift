import Domain
import Foundation

/// Half-finished additions in one small file, and half-finished visits in another.
public struct FileDraftStore: DraftStore {
    let file: URL, visits: URL

    public init(folder: URL) { (file, visits) = (folder.appending(path: "drafts.json"), folder.appending(path: "visits.json")) }

    public func load() -> [UUID: AddMachine.State] { read(file) ?? [:] }
    public func save(_ drafts: [UUID: AddMachine.State]) { write(drafts, to: file) }

    public func loadVisits() -> [VisitMachine.State] { read(visits) ?? [] }
    public func save(visits drafts: [VisitMachine.State]) { write(drafts, to: visits) }

    /// A draft that cannot be read is only a few taps lost, so it is ignored.
    private func read<Drafts: Decodable>(_ file: URL) -> Drafts? {
        (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Drafts.self, from: $0) }
    }

    private func write(_ drafts: some Encodable, to file: URL) {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(drafts).write(to: file, options: .atomic)
    }
}

public struct PhonePreferences: Preferences {
    public init() {}

    public var reminderOfferAnswered: Bool {
        get { UserDefaults.standard.bool(forKey: "reminderOfferAnswered") }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: "reminderOfferAnswered") }
    }

    public var backupOfferAnswered: Bool {
        get { UserDefaults.standard.bool(forKey: "backupOfferAnswered") }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: "backupOfferAnswered") }
    }

    /// If this cannot be read, the owner is asked for a folder again. The copies in the old one stay.
    public var backup: BackupMachine.State {
        get { UserDefaults.standard.data(forKey: "backup").flatMap { try? JSONDecoder().decode(BackupMachine.State.self, from: $0) } ?? .init() }
        nonmutating set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: "backup") }
    }
}
