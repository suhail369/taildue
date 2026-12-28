import DesignSystem
import Domain
import PhotosUI
import SwiftUI

/// The pet's picture with a button to choose a photo. The phone's own picker runs outside the app,
/// so TailDue gets the one chosen photo and needs no permission for the rest.
struct PhotoField: View {
    let draft: PhotoDraft
    let kind: Pet.Kind?
    let color: PetColor
    let send: (PhotoDraft.Event) -> Void
    @Environment(AppModel.self) private var app
    @State private var chosen: PhotosPickerItem?

    var body: some View {
        VStack(spacing: Space.s2) {
            PetFace(kind: kind, photo: draft.photo, color: color, size: .large)
                .opacity(draft.isAdding ? 0.4 : 1)
                .overlay { if draft.isAdding { ProgressView() } }
            ChipRows(isCentred: true) {
                PhotosPicker(selection: $chosen, matching: .images) {
                    Label(draft.photo == nil ? "Add a photo" : "Change photo", systemImage: "photo.badge.plus")
                }
                if draft.photo != nil { Button("Remove photo") { send(.removed) } }
            }
            .buttonStyle(.chip())
            if draft.work == .failed {
                Text("This photo could not be added. Try another one.").font(.detail).foregroundStyle(Color.overdue)
            }
        }
        .frame(maxWidth: .infinity)
        .onChange(of: chosen) { _, item in if let item { add(item) } }
    }

    private func add(_ item: PhotosPickerItem) {
        chosen = nil
        let request = app.clock.newID(), photo = app.clock.newID()
        send(.chosen(request: request))
        Task {
            let picture = try? await item.loadTransferable(type: Data.self)
            let isKept = if let picture { await app.photos.keep(picture, as: photo) } else { false }
            send(isKept ? .kept(photo: photo, request: request) : .notKept(request: request))
        }
    }
}
