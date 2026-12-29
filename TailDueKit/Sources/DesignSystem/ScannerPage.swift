import SwiftUI
#if os(iOS)
import VisionKit
#endif

/// Fills the screen until the owner saves the scanned pages or cancels, and closes itself.
public protocol ScannerScreen: View {
    /// Gets the pages in the order in which they were scanned, or nil when the phone gave up.
    init(scanned: @escaping ([TakenPhoto]?) -> Void)
}

/// The phone's own scanner, as in the Notes app. It finds the edges of a page, straightens it, and goes on to the next one.
public struct ScannerPage: ScannerScreen {
    let scanned: ([TakenPhoto]?) -> Void
    @Environment(\.dismiss) private var dismiss

    public init(scanned: @escaping ([TakenPhoto]?) -> Void) { self.scanned = scanned }

    public var body: some View {
        #if os(iOS)
        Scanner(scanned: { scanned($0); dismiss() }, closed: { dismiss() }).ignoresSafeArea().background(.black)
        #else
        EmptyView()
        #endif
    }
}

extension EnvironmentValues {
    /// A simulator cannot scan, so the build for screen tests puts something in its place.
    @Entry public var scanner: any ScannerScreen.Type = ScannerPage.self
}

#if os(iOS)
private struct Scanner: UIViewControllerRepresentable {
    let scanned: ([TakenPhoto]?) -> Void
    let closed: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(scanned: scanned, closed: closed) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let scanned: ([TakenPhoto]?) -> Void
        let closed: () -> Void

        init(scanned: @escaping ([TakenPhoto]?) -> Void, closed: @escaping () -> Void) { (self.scanned, self.closed) = (scanned, closed) }

        func documentCameraViewController(_ scanner: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            let pages = ScannedPages(scan)
            scanned((0..<scan.pageCount).map { index in TakenPhoto { pages.file(at: index) } })
        }

        func documentCameraViewControllerDidCancel(_ scanner: VNDocumentCameraViewController) { closed() }

        func documentCameraViewController(_ scanner: VNDocumentCameraViewController, didFailWithError error: any Error) { scanned(nil) }
    }
}

/// Opens a page only when its turn has come. All pages of a thick booklet at once would not fit in the memory of a phone.
private nonisolated final class ScannedPages: @unchecked Sendable {
    private let scan: VNDocumentCameraScan
    /// Apple does not say whether two pages can be read at the same time, so they never are.
    private let lock = NSLock()

    init(_ scan: VNDocumentCameraScan) { self.scan = scan }

    func file(at index: Int) -> Data? {
        lock.withLock { autoreleasepool { scan.imageOfPage(at: index).jpegData(compressionQuality: 0.95) } }
    }
}
#endif
