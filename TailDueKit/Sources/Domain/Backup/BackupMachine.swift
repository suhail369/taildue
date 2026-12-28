import Foundation

/// Copies to the folder the owner picked.
///
///     no folder ──chosen──▶ idle ──asked, and something changed──▶ saving ──▶ idle, with the last copy or with what went wrong
///                           idle ──asked, nothing changed──▶ look for the last copy ──gone──▶ saving
///
/// One copy is saved at a time, and what changed meanwhile is saved right after. The phone's records are only ever read here.
public enum BackupMachine {
    public struct Folder: Equatable, Codable, Sendable {
        /// How the phone finds the folder again, also after a restart.
        public let bookmark: Data
        public let name: String

        public init(bookmark: Data, name: String) { (self.bookmark, self.name) = (bookmark, name) }
    }

    /// Kinds of failure the owner can do something about, and the rest.
    public enum Trouble: String, CaseIterable, Codable, Error, Sendable { case notUsable, folderGone, noRoom, unknown }

    public struct Copy: Equatable, Codable, Sendable {
        public let file: String
        public let made: Date
        let fingerprint: String
        /// Holds what a restore replaced, so it is never written over.
        var isKept = false
    }

    /// What the phone holds at this moment.
    public struct Need: Equatable, Sendable {
        let day: Day
        let fingerprint: String
        let isEmpty: Bool

        public init(day: Day, records: Records) { (self.day, fingerprint, isEmpty) = (day, records.fingerprint, records.isEmpty) }
    }

    public struct Job: Equatable, Sendable {
        public let id: UUID
        public let folder: Folder
        public let day: Day
        /// The file this app wrote before, if a newer version of the same records may take its place.
        public let replacing: String?
        let fingerprint: String
        var isKept = false
    }

    public enum Work: Equatable, Sendable { case idle, saving(Job) }

    public struct State: Equatable, Codable, Sendable {
        public internal(set) var folder: Folder?
        public internal(set) var last: Copy?
        public internal(set) var trouble: Trouble?
        public internal(set) var work = Work.idle
        /// The records are being replaced, so a copy made now could hold either the old or the new ones.
        var isRestoring = false

        public init() {}

        public var isSaving: Bool { work != .idle }

        /// After a restart nothing is being saved. An unfinished copy is noticed, because the last one still differs from the records.
        private enum CodingKeys: CodingKey { case folder, last, trouble }
    }

    /// Every `Need` is what the phone holds when the event is sent, not when the work began.
    public enum Event: Equatable, Sendable {
        case chosen(Folder, Need), notChosen, turnedOff
        /// The app was opened, was left, or the owner tapped "Try again".
        case asked(Need)
        /// The copy that was looked for is no longer in the folder.
        case gone(Copy, Need)
        /// `folder` is the same folder, which may have a new name or need a new bookmark.
        case saved(UUID, file: String, made: Date, folder: Folder, Need)
        case notSaved(UUID, Trouble, Need)
        /// A backup is about to take the place of the records. Said beforehand, because the app may be closed before it hears that it worked.
        case restoring
        /// It worked or it failed. Either way the records can be copied again.
        case restored(Need)
    }

    public enum Effect: Equatable, Sendable {
        case save(Job)
        /// Only needs an answer if the copy is gone.
        case look(for: Copy, in: Folder)
    }

    public static func handle(_ event: Event, in old: State, newID: () -> UUID) -> (State, [Effect]) {
        var state = old
        switch event {
        case .chosen(let folder, let need):
            (state.folder, state.last, state.trouble) = (folder, nil, nil)
            return ask(need, state, newID)
        case .notChosen: state.trouble = .notUsable
        case .turnedOff: (state.folder, state.last, state.trouble) = (nil, nil, nil)
        case .asked(let need):
            let (next, effects) = ask(need, state, newID)
            // Months can pass without a change, and all that time the owner counts on a copy that may have been deleted.
            guard effects.isEmpty, next.work == .idle, let folder = next.folder, let last = next.last else { return (next, effects) }
            return (next, [.look(for: last, in: folder)])
        case .gone(let copy, let need):
            guard state.last == copy else { return (old, []) }
            return ask(need, state, newID, again: true)
        case .restoring:
            state.isRestoring = true
            state.last?.isKept = true
            // A copy that is still being saved holds what is replaced, too.
            if case .saving(var job) = state.work {
                job.isKept = true
                state.work = .saving(job)
            }
        case .restored(let need):
            state.isRestoring = false
            return ask(need, state, newID)
        case .saved(let id, let file, let made, let folder, let need):
            guard case .saving(let job) = old.work, job.id == id else { return (old, []) }
            state.work = .idle
            // The answer says nothing about a folder that was picked meanwhile.
            if state.folder == job.folder {
                (state.folder, state.last, state.trouble) = (folder, Copy(file: file, made: made, fingerprint: job.fingerprint, isKept: job.isKept), nil)
            }
            return ask(need, state, newID)
        case .notSaved(let id, let trouble, let need):
            guard case .saving(let job) = old.work, job.id == id else { return (old, []) }
            state.work = .idle
            guard state.folder == job.folder else { return ask(need, state, newID) }
            // Trying again at once would only fail again. That happens the next time the app is opened or left.
            state.trouble = trouble
        }
        return (state, [])
    }

    private static func ask(_ need: Need, _ old: State, _ newID: () -> UUID, again: Bool = false) -> (State, [Effect]) {
        // An empty app never saves a copy, so a new phone cannot replace a good one.
        guard let folder = old.folder, old.work == .idle, !old.isRestoring, !need.isEmpty else { return (old, []) }
        // After a problem the copy is saved again even if nothing changed, because only that shows whether the problem is over.
        guard old.last?.fingerprint != need.fingerprint || old.trouble != nil || again else { return (old, []) }
        let job = Job(id: newID(), folder: folder, day: need.day, replacing: old.last?.isKept == true ? nil : old.last?.file, fingerprint: need.fingerprint)
        var state = old
        state.work = .saving(job)
        return (state, [.save(job)])
    }
}
