import Foundation

/// A photo while the form around it is being filled in: of a pet, or of its city licence. A big picture, or one that is still in iCloud, takes a moment.
public struct PhotoDraft: Equatable, Sendable {
    public enum Work: Equatable, Sendable { case idle, adding(UUID), failed }
    public enum Event: Equatable, Sendable {
        case chosen(request: UUID)
        case kept(photo: UUID, request: UUID)
        case notKept(request: UUID)
        case removed
    }

    public private(set) var photo: UUID?
    public private(set) var work = Work.idle

    public init(_ photo: UUID? = nil) { self.photo = photo }

    public var isAdding: Bool { if case .adding = work { true } else { false } }

    public mutating func handle(_ event: Event) {
        switch event {
        case .chosen(let request): work = .adding(request)
        // Only the newest choice counts. A slow answer to an earlier one would bring back the wrong picture.
        case .kept(let photo, let request): if work == .adding(request) { (self.photo, work) = (photo, .idle) }
        case .notKept(let request): if work == .adding(request) { work = .failed }
        case .removed: (photo, work) = (nil, .idle)
        }
    }
}
