import AVFoundation
import Domain

/// Whether the phone lets TailDue use its camera. The camera on the screen is Apple's own.
public struct PhoneCamera: CameraAccess {
    public init() {}

    public var isThere: Bool { AVCaptureDevice.default(for: .video) != nil }

    public func permission() -> CameraPermission {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .notDetermined: .notAsked
        case .authorized: .on
        case .restricted: .blocked
        default: .off
        }
    }

    public func ask() async -> CameraPermission {
        _ = await AVCaptureDevice.requestAccess(for: .video)
        return permission()
    }
}
