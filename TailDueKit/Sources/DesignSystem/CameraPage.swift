import SwiftUI

/// A photo that was just taken. It is only in memory until the app keeps it.
public struct TakenPhoto: Sendable {
    private let make: @Sendable () -> Data?

    public init(_ make: @escaping @Sendable () -> Data?) { self.make = make }

    /// As a file, like a photo from the library. Nearly without loss, because it is made smaller later.
    @concurrent public func file() async -> Data? { make() }
}

/// Fills the screen until a photo was taken or the owner cancels, and closes itself.
public protocol CameraScreen: View {
    init(taken: @escaping (TakenPhoto) -> Void)
}

/// The phone's own camera, with its own buttons to take the photo again or to use it.
public struct CameraPage: CameraScreen {
    let taken: (TakenPhoto) -> Void
    @Environment(\.dismiss) private var dismiss

    public init(taken: @escaping (TakenPhoto) -> Void) { self.taken = taken }

    public var body: some View {
        #if os(iOS)
        Camera(taken: { taken($0); dismiss() }, closed: { dismiss() }).ignoresSafeArea().background(.black)
        #else
        EmptyView()
        #endif
    }
}

extension EnvironmentValues {
    /// A simulator has no camera, so the build for screen tests puts something in its place.
    @Entry public var camera: any CameraScreen.Type = CameraPage.self
}

#if os(iOS)
private struct Camera: UIViewControllerRepresentable {
    let taken: (TakenPhoto) -> Void
    let closed: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(taken: taken, closed: closed) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let camera = UIImagePickerController()
        // Without a camera, setting this would stop the app.
        if UIImagePickerController.isSourceTypeAvailable(.camera) { camera.sourceType = .camera }
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ camera: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let taken: (TakenPhoto) -> Void
        let closed: () -> Void

        init(taken: @escaping (TakenPhoto) -> Void, closed: @escaping () -> Void) { (self.taken, self.closed) = (taken, closed) }

        func imagePickerController(_ camera: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            guard let image = info[.originalImage] as? UIImage else { return closed() }
            taken(TakenPhoto { image.jpegData(compressionQuality: 0.95) })
        }

        func imagePickerControllerDidCancel(_ camera: UIImagePickerController) { closed() }
    }
}
#endif
