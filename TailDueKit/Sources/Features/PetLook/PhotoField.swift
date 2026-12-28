import DesignSystem
import Domain
import PhotosUI
import SwiftUI

/// The pet's picture with a button to choose a photo.
struct PhotoField: View {
    let draft: PhotoDraft
    let kind: Pet.Kind?
    let color: PetColor
    let send: (PhotoDraft.Event) -> Void

    var body: some View {
        VStack(spacing: Space.s2) {
            PetFace(kind: kind, photo: draft.photo, color: color, size: .large)
                .opacity(draft.isAdding ? 0.4 : 1)
                .overlay { if draft.isAdding { ProgressView() } }
            PhotoButtons(draft: draft, use: .pet, isCentred: true, send: send)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Chooses, changes and removes one photo. The phone's own picker runs outside the app,
/// so TailDue gets the one chosen photo and needs no permission for the rest.
struct PhotoButtons: View {
    let draft: PhotoDraft
    let use: PhotoUse
    var isCentred = false
    let send: (PhotoDraft.Event) -> Void
    @Environment(AppModel.self) private var app
    @State private var chosen: PhotosPickerItem?

    var body: some View {
        VStack(alignment: isCentred ? .center : .leading, spacing: Space.s2) {
            ChipRows(isCentred: isCentred) {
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
        .onChange(of: chosen) { _, item in if let item { add(item) } }
    }

    private func add(_ item: PhotosPickerItem) {
        chosen = nil
        let request = app.clock.newID(), photo = app.clock.newID()
        send(.chosen(request: request))
        Task {
            let picture = try? await item.loadTransferable(type: Data.self)
            let isKept = if let picture { use == .pet ? await app.photos.keep(picture, as: photo) : await app.photos.keepPage(picture, as: photo) } else { false }
            send(isKept ? .kept(photo: photo, request: request) : .notKept(request: request))
        }
    }
}
