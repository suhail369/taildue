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
            PhotoButtons(draft: draft, isOfPet: true, send: send)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Chooses, changes and removes one photo. The phone's own picker runs outside the app,
/// so TailDue gets the one chosen photo and needs no permission for the rest.
struct PhotoButtons: View {
    let draft: PhotoDraft
    /// A pet's photo is moved and zoomed first. A photo of a licence stays whole.
    var isOfPet = false
    let send: (PhotoDraft.Event) -> Void
    @Environment(AppModel.self) private var app
    @State private var chosen: PhotosPickerItem?
    @State private var open: OpenPicture?
    @State private var newest: UUID?

    var body: some View {
        VStack(alignment: isOfPet ? .center : .leading, spacing: Space.s2) {
            ChipRows(isCentred: isOfPet) {
                PhotosPicker(selection: $chosen, matching: .images) {
                    Label(draft.photo == nil ? "Add a photo" : "Change photo", systemImage: "photo.badge.plus")
                }
                if let photo = draft.photo {
                    if isOfPet { Button("Crop photo", systemImage: "crop") { frame { await app.photos.open(photo, for: $0) } } }
                    Button("Remove photo") { send(.removed) }
                }
            }
            .buttonStyle(.chip())
            if draft.work == .failed {
                Text("This photo could not be added. Try another one.").font(.detail).foregroundStyle(Color.overdue)
            }
        }
        .onChange(of: chosen) { _, item in if let item { add(item) } }
        .cover(framed) { picture in
            PhotoFrame(picture: picture) { crop in keep(picture, crop) }.holdsTheScreen().environment(app)
        }
    }

    /// The page is open for exactly as long as the draft says that a photo is being framed.
    private var framed: Binding<OpenPicture?> {
        Binding(get: { open.flatMap { $0.id == draft.framing ? $0 : nil } }, set: { picture in
            guard picture == nil else { return }
            open = nil
            if let request = draft.framing { send(.closed(request: request)) }
        })
    }

    private func add(_ item: PhotosPickerItem) {
        chosen = nil
        if isOfPet {
            frame { request in if let picture = try? await item.loadTransferable(type: Data.self) { await app.photos.open(picture, for: request) } else { nil } }
        } else {
            let request = app.clock.newID()
            send(.chosen(request: request))
            keep(request) { photo in if let picture = try? await item.loadTransferable(type: Data.self) { await app.photos.keepPage(picture, as: photo) } else { false } }
        }
    }

    private func frame(_ load: @escaping (UUID) async -> OpenPicture?) {
        let request = app.clock.newID()
        newest = request
        send(.chosen(request: request))
        Task {
            let picture = await load(request)
            // An earlier choice that comes late must not take the place of the newest one.
            guard newest == request else { return }
            open = picture
            send(picture == nil ? .notKept(request: request) : .opened(request: request))
        }
    }

    private func keep(_ picture: OpenPicture, _ crop: PhotoCrop) {
        send(.framed(request: picture.id))
        open = nil
        keep(picture.id) { await app.photos.keep(picture, crop, as: $0) }
    }

    private func keep(_ request: UUID, _ store: @escaping (UUID) async -> Bool) {
        let photo = app.clock.newID()
        Task { send(await store(photo) ? .kept(photo: photo, request: request) : .notKept(request: request)) }
    }
}
