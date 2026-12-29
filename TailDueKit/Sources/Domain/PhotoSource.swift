import Foundation

/// Where a new photo comes from: taken now, or chosen from the phone's photos.
///
///     closed ──▶ offering ──▶ asking ──▶ camera ──▶ closed
///                    │           └─────▶ refused ──▶ library
///                    └──▶ library ──▶ closed
///
/// The phone asks for its camera only once, and only after the owner tapped "Take a photo".
public struct PhotoSource: Equatable, Sendable {
    public enum Page: Equatable, Sendable {
        case closed, offering, asking(UUID), camera, library
        /// The owner can allow the camera in the phone's settings, unless somebody else decides over this phone.
        case refused(canAllow: Bool)
    }

    public enum Event: Equatable, Sendable {
        case wanted(hasCamera: Bool)
        case camera(CameraPermission, request: UUID)
        case answered(CameraPermission, request: UUID)
        case library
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
        case .camera(.notAsked, let request):
            page = .asking(request)
            return .ask(request: request)
        case .camera(let permission, _): page = PhotoSource.page(for: permission)
        case .answered(let permission, let request): if page == .asking(request) { page = PhotoSource.page(for: permission) }
        case .library: page = .library
        case .left(let left): if page == left { page = .closed }
        }
        return nil
    }

    private static func page(for permission: CameraPermission) -> Page {
        switch permission {
        case .on: .camera
        case .off: .refused(canAllow: true)
        case .blocked: .refused(canAllow: false)
        // The phone gave no answer. The owner can tap the button again.
        case .notAsked: .closed
        }
    }
}
