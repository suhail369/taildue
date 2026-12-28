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
    /// Apple documents it as safe to use from anywhere, but has not marked it so for Swift.
    nonisolated(unsafe) let defaults: UserDefaults
    /// The name under which the phone keeps what belongs to this app alone.
    let own: String

    public init(_ defaults: UserDefaults = .standard, own: String = Bundle.main.bundleIdentifier ?? "") { (self.defaults, self.own) = (defaults, own) }

    public var reminderOfferAnswered: Bool {
        get { defaults.bool(forKey: "reminderOfferAnswered") }
        nonmutating set { defaults.set(newValue, forKey: "reminderOfferAnswered") }
    }

    public var backupOfferAnswered: Bool {
        get { defaults.bool(forKey: "backupOfferAnswered") }
        nonmutating set { defaults.set(newValue, forKey: "backupOfferAnswered") }
    }

    /// If this cannot be read, the owner is asked for a folder again. The copies in the old one stay.
    public var backup: BackupMachine.State {
        get { read("backup") ?? .init() }
        nonmutating set { write(newValue, "backup") }
    }

    public var settings: AppSettings {
        get { read("settings") ?? .init() }
        nonmutating set { write(newValue, "settings") }
    }

    /// Where the phone's own settings keep the language of an app, so the two never disagree and the next start is in this language too.
    private static let languages = "AppleLanguages"

    public var language: AppLanguage? {
        get { (defaults.persistentDomain(forName: own)?[PhonePreferences.languages] as? [String]).map(AppLanguage.init(for:)) }
        nonmutating set {
            defaults.removeObject(forKey: PhonePreferences.languages)
            guard let newValue else { return }
            // The phone's languages stay behind it, for screens of Apple that do not speak this one.
            let phone = defaults.stringArray(forKey: PhonePreferences.languages) ?? []
            let first = phone.first { AppLanguage(for: [$0]) == newValue && $0.hasPrefix(newValue.rawValue) } ?? newValue.rawValue
            defaults.set([first] + phone.filter { $0 != first }, forKey: PhonePreferences.languages)
        }
    }

    public var spoken: AppLanguage { AppLanguage(for: defaults.stringArray(forKey: PhonePreferences.languages) ?? []) }

    private func read<Value: Decodable>(_ key: String) -> Value? { defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) } }
    private func write(_ value: some Encodable, _ key: String) { defaults.set(try? JSONEncoder().encode(value), forKey: key) }
}
