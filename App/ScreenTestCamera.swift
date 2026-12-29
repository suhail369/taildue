#if SCREEN_TESTS
import DesignSystem
import Domain
import Services
import SwiftUI

/// A simulator has no camera. The question whether TailDue may use it is still the phone's real one.
struct ScreenTestCamera: CameraAccess {
    let isThere = true
    func permission() -> CameraPermission { PhoneCamera().permission() }
    func ask() async -> CameraPermission { await PhoneCamera().ask() }
}

/// Stands where Apple's camera opens, and has the same buttons.
struct ScreenTestCameraPage: CameraScreen {
    let taken: (TakenPhoto) -> Void
    @Environment(\.dismiss) private var dismiss

    init(taken: @escaping (TakenPhoto) -> Void) { self.taken = taken }

    var body: some View {
        VStack(spacing: 40) {
            Text(verbatim: "Camera for tests")
            Image(uiImage: ScreenTestCameraPage.photo).resizable().scaledToFit()
            HStack {
                Button { dismiss() } label: { Text(verbatim: "Cancel") }
                Spacer()
                Button { taken(TakenPhoto { ScreenTestCameraPage.photo.jpegData(compressionQuality: 0.95) }); dismiss() } label: { Text(verbatim: "Use Photo") }
            }
            .padding()
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
    }

    /// As large as a real one, and stored the way an iPhone held upright stores it: on its side, with a note which way is up.
    private nonisolated static let photo: UIImage = {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let lying = UIGraphicsImageRenderer(size: CGSize(width: 4032, height: 3024), format: format).image { page in
            UIColor(red: 0.45, green: 0.7, blue: 0.55, alpha: 1).setFill()
            page.fill(CGRect(x: 0, y: 0, width: 4032, height: 3024))
            page.cgContext.translateBy(x: 0, y: 3024)
            page.cgContext.rotate(by: -.pi / 2)
            ("🐶" as NSString).draw(at: CGPoint(x: 560, y: 900), withAttributes: [.font: UIFont.systemFont(ofSize: 1600)])
            ("RABIES  Batch 7K-2291" as NSString).draw(at: CGPoint(x: 400, y: 3300), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 180)])
        }
        return UIImage(cgImage: lying.cgImage!, scale: 1, orientation: .right)
    }()
}
#endif
