import AVFoundation
import Domain
#if os(iOS)
import VisionKit
#endif

/// Whether the phone lets TailDue use its camera. The camera on the screen is Apple's own.
public struct PhoneCamera: CameraAccess {
    public init() {}

    public var isThere: Bool { AVCaptureDevice.default(for: .video) != nil }

    @MainActor public var canScan: Bool {
        #if os(iOS)
        VNDocumentCameraViewController.isSupported
        #else
        false
        #endif
    }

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
