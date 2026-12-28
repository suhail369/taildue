import Foundation

/// Bringing the records back from a backup.
///
///     choosing ──▶ opening ──▶ found ──▶ replacing ──▶ done
///
/// Nothing on the phone changes before `replacing`, and then either everything is replaced or nothing.
public enum RestoreMachine {
    public enum Source: Equatable, Sendable {
        /// The folder the app saves copies in, with one file for each day.
        case folder(URL)
        /// One file with everything in it, or a single day's file.
        case file(URL)
        /// What the phone held before the last restore.
        case beforeRestore
    }

    public enum Trouble: Error, Equatable, Sendable { case notABackup, tooNew, damaged, noCopies, cannotOpen, notReplaced }

    /// What was in the backup, already checked.
    public struct Content: Equatable, Sendable {
        public let backup: Backup
        /// Photos that are named in the backup but are not there.
        public let missingPhotos: Int

        public init(backup: Backup, missingPhotos: Int) { (self.backup, self.missingPhotos) = (backup, missingPhotos) }
    }

    /// The answer to `open`. A folder also says which days it has, even if the file of this one is damaged.
    public struct Opened: Equatable, Sendable {
        public let copies: [BackupName]
        public let copy: BackupName?
        public let content: Result<Content, Trouble>

        public init(copies: [BackupName] = [], copy: BackupName? = nil, content: Result<Content, Trouble>) { (self.copies, self.copy, self.content) = (copies, copy, content) }
    }

    public enum Step: Equatable, Sendable { case choosing, opening(UUID), found, replacing(UUID), done(missingPhotos: Int) }

    public struct State: Equatable, Sendable {
        public internal(set) var step = Step.choosing
        public internal(set) var source: Source?
        /// The days to choose from, newest first. Empty for a single file.
        public internal(set) var copies: [BackupName] = []
        public internal(set) var copy: BackupName?
        public internal(set) var content: Content?
        public internal(set) var trouble: Trouble?

        public init() {}

        /// Closing now would hide whether the records were replaced.
        public var isReplacing: Bool { if case .replacing = step { true } else { false } }
    }

    public enum Event: Equatable, Sendable {
        case picked(Source), notPicked, pickedCopy(BackupName)
        case opened(UUID, Opened)
        case replace
        case replaced(UUID, missingPhotos: Int), notReplaced(UUID)
        case back
    }

    public enum Effect: Equatable, Sendable {
        /// Opens the newest copy of a folder when no day is named.
        case open(Source, BackupName?, request: UUID)
        case replace(Source, BackupName?, Backup, request: UUID)
    }

    public static func handle(_ event: Event, in old: State, newID: () -> UUID) -> (State, [Effect]) {
        var state = old
        switch (event, old.step) {
        case (.picked(let source), .choosing), (.picked(let source), .found):
            let request = newID()
            state = State()
            (state.source, state.step) = (source, .opening(request))
            return (state, [.open(source, nil, request: request)])
        case (.notPicked, .choosing): state.trouble = .cannotOpen
        case (.pickedCopy(let copy), .found):
            guard let source = old.source, old.copies.contains(copy), copy != old.copy else { return (old, []) }
            let request = newID()
            (state.step, state.copy, state.content, state.trouble) = (.opening(request), copy, nil, nil)
            return (state, [.open(source, copy, request: request)])
        case (.opened(let id, let opened), .opening(let request)):
            guard id == request else { return (old, []) }
            switch opened.content {
            case .success(let content): (state.content, state.trouble) = (content, nil)
            case .failure(let trouble):
                // With other days to choose from the owner stays here. Otherwise there is nothing to see.
                if opened.copies.isEmpty { state = State() }
                state.trouble = trouble
                if opened.copies.isEmpty { return (state, []) }
            }
            (state.step, state.copies, state.copy) = (.found, opened.copies, opened.copy)
        case (.replace, .found):
            guard let source = old.source, let content = old.content else { return (old, []) }
            let request = newID()
            (state.step, state.trouble) = (.replacing(request), nil)
            return (state, [.replace(source, old.copy, content.backup, request: request)])
        case (.replaced(let id, let missingPhotos), .replacing(let request)):
            guard id == request else { return (old, []) }
            state.step = .done(missingPhotos: missingPhotos)
        case (.notReplaced(let id), .replacing(let request)):
            guard id == request else { return (old, []) }
            (state.step, state.trouble) = (.found, .notReplaced)
        // Going back while a file is still being opened makes its answer come too late to matter.
        case (.back, .opening), (.back, .found): state = State()
        default: return (old, [])
        }
        return (state, [])
    }
}
