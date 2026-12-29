import DesignSystem
import Domain
import PhotosUI
import SwiftUI

/// A photo the owner just took or chose. Its file can take a moment, for example when it is still in iCloud.
struct NewPhoto: Sendable {
    let file: @Sendable () async -> Data?

    init(_ taken: TakenPhoto) { file = { await taken.file() } }
    init(_ chosen: PhotosPickerItem) { file = { try? await chosen.loadTransferable(type: Data.self) } }
}

extension View {
    /// Asks "Take a photo" or "Choose a photo", and carries out what `PhotoSource` decides. Without a camera the phone's photos open at once.
    /// `limit` is how many can be chosen. The camera always gives one.
    func newPhoto(isOpen: Binding<Bool>, limit: Int = 1, added: @escaping ([NewPhoto]) -> Void) -> some View {
        modifier(NewPhotoPages(isOpen: isOpen, limit: limit, added: added))
    }
}

/// The phone's photo picker runs outside the app, so TailDue gets only the chosen photos and needs no permission for the rest.
/// The camera does need one.
private struct NewPhotoPages: ViewModifier {
    @Binding var isOpen: Bool
    let limit: Int
    let added: ([NewPhoto]) -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.camera) private var camera
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var source = PhotoSource()
    @State private var chosen: [PhotosPickerItem] = []
    @State private var taken: TakenPhoto?

    func body(content: Content) -> some View {
        content
            // Beside the button that was tapped. With very large text that is too narrow for the words, so it takes the whole width.
            .confirmationDialog("Add a photo", isPresented: isOn(.offering, if: !textSize.isAccessibilitySize), titleVisibility: .visible) { offer } message: { hint }
            .alert("Add a photo", isPresented: isOn(.offering, if: textSize.isAccessibilitySize)) { offer } message: { hint }
            .cover(cameraIsOn, closed: handOver) { _ in
                AnyView(camera.init { taken = $0 }).holdsTheScreen().environment(app)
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
        Button("Take a photo") { send(.camera(app.camera.permission(), request: app.clock.newID())) }
        Button(limit == 1 ? "Choose a photo" : "Choose photos") { send(.library) }
        Button("Cancel", role: .cancel) {}
    }

    /// Somebody who looks for the photo in the Photos app later would not find it there.
    private var hint: Text { Text("Photos you take are kept only in TailDue.") }

    private func isOn(_ page: PhotoSource.Page, if fits: Bool = true) -> Binding<Bool> {
        Binding { fits && source.page == page } set: { if !$0, fits { send(.left(page)) } }
    }

    private struct CameraIsOn: Identifiable { let id = 0 }

    private var cameraIsOn: Binding<CameraIsOn?> {
        Binding { source.page == .camera ? CameraIsOn() : nil } set: { if $0 == nil { send(.left(.camera)) } }
    }

    /// Only after the camera has gone, because the next page cannot open before.
    private func handOver() {
        guard let photo = taken else { return }
        taken = nil
        added([NewPhoto(photo)])
    }

    private func send(_ event: PhotoSource.Event) {
        guard case .ask(let request) = source.handle(event) else { return }
        Task { send(.answered(await app.camera.ask(), request: request)) }
    }
}
