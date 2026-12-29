import DesignSystem
import Domain
import PhotosUI
import SwiftUI

/// A photo the owner just took, scanned or chose. Its file can take a moment, for example when it is still in iCloud.
struct NewPhoto: Sendable {
    let file: @Sendable () async -> Data?

    init(_ taken: TakenPhoto) { file = { await taken.file() } }
    init(_ chosen: PhotosPickerItem) { file = { try? await chosen.loadTransferable(type: Data.self) } }
}

extension View {
    /// Asks "Take a photo" or "Choose a photo", and carries out what `PhotoSource` decides. Without a camera the phone's photos open at once.
    /// `limit` is how many can be chosen. The camera always gives one. `ofPaper` offers scanning too, which can give more than `limit`:
    /// nobody should lose a page that is already scanned.
    func newPhoto(isOpen: Binding<Bool>, limit: Int = 1, ofPaper: Bool = false, added: @escaping ([NewPhoto]) -> Void) -> some View {
        modifier(NewPhotoPages(isOpen: isOpen, limit: limit, isPaper: ofPaper, added: added))
    }
}

/// The phone's photo picker runs outside the app, so TailDue gets only the chosen photos and needs no permission for the rest.
/// The camera does need one.
private struct NewPhotoPages: ViewModifier {
    @Binding var isOpen: Bool
    let limit: Int
    let isPaper: Bool
    let added: ([NewPhoto]) -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.camera) private var camera
    @Environment(\.scanner) private var scanner
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var source = PhotoSource()
    @State private var chosen: [PhotosPickerItem] = []
    @State private var taken: [TakenPhoto] = []
    @State private var scanFailed = false

    func body(content: Content) -> some View {
        content
            // Beside the button that was tapped. With very large text that is too narrow for the words, so it takes the whole width.
            .confirmationDialog("Add a photo", isPresented: isOn(.offering, if: !textSize.isAccessibilitySize), titleVisibility: .visible) { offer } message: { hint }
            .alert("Add a photo", isPresented: isOn(.offering, if: textSize.isAccessibilitySize)) { offer } message: { hint }
            .cover(cameraIsOn, closed: handOver) { on in
                page(for: on.use).holdsTheScreen().environment(app)
            }
            .alert("The pages could not be scanned", isPresented: isOn(.scanFailed)) {
                Button("Take a photo") { use(.photo) }
                Button(chooseTitle) { send(.library) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Nothing was added. Take a photo instead, or try again later.")
            }
            .alert("TailDue cannot use the camera", isPresented: isOn(.refused(canAllow: true))) {
                Button("Choose a photo") { send(.library) }
                Button("Open the phone’s settings") { if let url = PhoneSettings.app { openURL(url) } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Choose a photo you already took, or allow the camera in the phone’s settings. TailDue then starts again, so save first what you typed.")
            }
            .alert("TailDue cannot use the camera", isPresented: isOn(.refused(canAllow: false))) {
                Button("Choose a photo") { send(.library) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The camera is blocked on this phone, for example by Screen Time. Choose a photo you already took.")
            }
            .photosPicker(isPresented: isOn(.library), selection: $chosen, maxSelectionCount: limit, selectionBehavior: .ordered, matching: .images)
            .onChange(of: isOpen) { _, isWanted in
                guard isWanted else { return }
                isOpen = false
                send(.wanted(hasCamera: app.camera.isThere))
            }
            .onChange(of: chosen) { _, items in
                guard !items.isEmpty else { return }
                chosen = []
                added(items.map(NewPhoto.init))
            }
    }

    @ViewBuilder private var offer: some View {
        if scans { Button(limit == 1 ? "Scan a page" : "Scan pages") { use(.scan) } }
        Button("Take a photo") { use(.photo) }
        Button(chooseTitle) { send(.library) }
        Button("Cancel", role: .cancel) {}
    }

    private var chooseTitle: LocalizedStringKey { limit == 1 ? "Choose a photo" : "Choose photos" }

    private var scans: Bool { isPaper && app.camera.canScan }

    /// Somebody who looks for the photo in the Photos app later would not find it there.
    private var hint: Text { scans ? Text("Scanning straightens the page. Scans and photos you take are kept only in TailDue.") : Text("Photos you take are kept only in TailDue.") }

    private func use(_ use: PhotoSource.Use) { send(.camera(use, app.camera.permission(), request: app.clock.newID())) }

    private func page(for use: PhotoSource.Use) -> AnyView {
        switch use {
        case .photo: AnyView(camera.init { taken = [$0] })
        case .scan: AnyView(scanner.init { if let pages = $0 { taken = pages } else { scanFailed = true } })
        }
    }

    private func isOn(_ page: PhotoSource.Page, if fits: Bool = true) -> Binding<Bool> {
        Binding { fits && source.page == page } set: { if !$0, fits { send(.left(page)) } }
    }

    private struct CameraIsOn: Identifiable {
        let use: PhotoSource.Use
        var id: PhotoSource.Use { use }
    }

    private var cameraIsOn: Binding<CameraIsOn?> {
        Binding { if case .camera(let use) = source.page { CameraIsOn(use: use) } else { nil } } set: {
            if $0 == nil, case .camera = source.page { send(.left(source.page)) }
        }
    }

    /// Only after the camera has gone, because the next page cannot open before.
    private func handOver() {
        if scanFailed { send(.scanFailed) }
        scanFailed = false
        guard !taken.isEmpty else { return }
        let photos = taken.map(NewPhoto.init)
        taken = []
        added(photos)
    }

    private func send(_ event: PhotoSource.Event) {
        guard case .ask(let request) = source.handle(event) else { return }
        Task { send(.answered(await app.camera.ask(), request: request)) }
    }
}
