import Foundation

/// Where a new photo comes from: taken or scanned now, or chosen from the phone's photos.
///
///     closed ──▶ offering ──▶ asking ──▶ camera ──▶ closed ──▶ scanFailed ──▶ camera or library
///                    │           └─────▶ refused ──▶ library
///                    └──▶ library ──▶ closed
///
/// The phone asks for its camera only once, and only after the owner tapped "Take a photo" or "Scan pages".
public struct PhotoSource: Equatable, Sendable {
    /// One photo as it is, or pages of paper, each cut out and straightened. Both use the same camera and the same permission.
    public enum Use: CaseIterable, Sendable { case photo, scan }

    public enum Page: Equatable, Sendable {
        case closed, offering, asking(UUID, for: Use), camera(Use), library
        /// The owner can allow the camera in the phone's settings, unless somebody else decides over this phone.
        case refused(canAllow: Bool)
        case scanFailed
    }

    public enum Event: Equatable, Sendable {
        case wanted(hasCamera: Bool)
        case camera(Use, CameraPermission, request: UUID)
        case answered(CameraPermission, request: UUID)
        case library
        /// The phone gave up on scanning. Reported after its page has closed.
        case scanFailed
        /// A page has closed. It says which one, because the next one can be open already.
        case left(Page)
    }

    public enum Effect: Equatable, Sendable { case ask(request: UUID) }

    public private(set) var page = Page.closed

    public init() {}

    public mutating func handle(_ event: Event) -> Effect? {
        switch event {
        // From everywhere, so a page that never opened cannot leave the button dead.
        case .wanted(let hasCamera): page = hasCamera ? .offering : .library
        // Also when the question has closed already. The phone may report that before it reports the answer.
        case .camera(let use, .notAsked, let request):
            page = .asking(request, for: use)
            return .ask(request: request)
        case .camera(let use, let permission, _): page = PhotoSource.page(for: use, permission)
        case .answered(let permission, let request):
            if case .asking(request, let use) = page { page = PhotoSource.page(for: use, permission) }
        case .library: page = .library
        // Only when nothing else is open, so it cannot push away what the owner does meanwhile.
        case .scanFailed: if page == .closed { page = .scanFailed }
        case .left(let left): if page == left { page = .closed }
        }
        return nil
    }

    private static func page(for use: Use, _ permission: CameraPermission) -> Page {
        switch permission {
        case .on: .camera(use)
        case .off: .refused(canAllow: true)
        case .blocked: .refused(canAllow: false)
        // The phone gave no answer. The owner can tap the button again.
        case .notAsked: .closed
        }
    }
}
