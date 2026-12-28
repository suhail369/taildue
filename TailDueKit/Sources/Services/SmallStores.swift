import Domain
import Foundation

/// Half-finished additions in one small file.
public struct FileDraftStore: DraftStore {
    let file: URL

    public init(folder: URL) { file = folder.appending(path: "drafts.json") }

    /// A draft that cannot be read is only a few taps lost, so it is ignored.
    public func load() -> [UUID: AddMachine.State] {
        guard let data = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([UUID: AddMachine.State].self, from: data)) ?? [:]
    }

    public func save(_ drafts: [UUID: AddMachine.State]) {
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
}
