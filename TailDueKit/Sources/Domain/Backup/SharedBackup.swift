import Foundation

/// The one file with everything in it, from the tap until the owner has sent or stored it.
public struct SharedBackup: Equatable, Sendable {
    public enum Work: Equatable, Sendable { case idle, making(UUID), ready(URL), failed }
    public enum Event: Equatable, Sendable { case asked(request: UUID), made(URL, request: UUID), notMade(request: UUID), handedOver }

    public private(set) var work = Work.idle

    public init() {}

    /// Returns true when a file has to be made.
    public mutating func handle(_ event: Event) -> Bool {
        switch event {
        case .asked(let request):
            // With many photos this takes a moment, and a second tap must not start it again.
            if case .making = work { return false }
            work = .making(request)
            return true
        case .made(let file, let request): if work == .making(request) { work = .ready(file) }
        case .notMade(let request): if work == .making(request) { work = .failed }
        case .handedOver: if case .ready = work { work = .idle }
        }
        return false
    }
}
