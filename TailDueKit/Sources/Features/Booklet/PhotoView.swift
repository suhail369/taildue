import DesignSystem
import Domain
import SwiftUI

/// A pet's booklet photos, one at a time over the whole screen. From here the owner types in what is on them.
struct PhotoView: View {
    let start: OpenPhoto
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var shown: UUID
    /// Photos without a file. There is nothing to read on them, so nothing to add from them.
    @State private var missing: Set<UUID> = []
    /// Photos of more than one sticker. The others have nothing to cut out.
    @State private var pages: Set<UUID> = []
    @State private var cutter = StickerCutter()
    @State private var isDeleting = false
    @State private var saveFailed = false

    init(start: OpenPhoto) {
        self.start = start
        _shown = State(initialValue: start.photo)
    }

    private var photo: BookletPhoto? { app.records.booklet[shown] }

    var body: some View {
        Group {
            if let photo, let pet = app.records.pets[photo.petID] {
                let all = app.records.booklet(of: pet.id)
                TabView(selection: $shown) {
                    ForEach(Array(all.enumerated()), id: \.element.id) { index, photo in
                        WholePage(id: photo.id, missing: $missing, pages: $pages, label: Text("Booklet photo \(index + 1) of \(all.count)")).tag(photo.id)
                    }
                }
                .swipedPages()
                .safeAreaInset(edge: .bottom, spacing: 0) { bar(photo, pet) }
                .pageTitle("\((all.firstIndex(of: photo) ?? 0) + 1) of \(all.count)")
                .toolbar { if pet.archived == nil { ToolbarItem(placement: .primaryAction) { menu(photo, all) } } }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .deepScreen()
        .alert("Could not save. Nothing was changed.", isPresented: $saveFailed) {}
        .cutsStickers(cutter, app: app)
    }

    // MARK: What is on it

    private func bar(_ photo: BookletPhoto, _ pet: Pet) -> some View {
        let doses = app.records.doses(from: photo.id), canChange = pet.archived == nil && !missing.contains(photo.id) && app.records.note(on: photo) != .licence
        return VStack(alignment: .leading, spacing: Space.s3) {
            Beside {
                app.records.note(on: photo).label.font(.rowTitle).frame(maxWidth: .infinity, alignment: .leading)
                if canChange, pages.contains(photo.id) {
                    Button("Cut out a sticker", systemImage: "crop") { cutter.open(photo.id, for: start.dose, app: app) { shown = $0 } }.buttonStyle(.chip()).layoutPriority(1)
                }
            }
            // Says which stickers of a full page were typed in already.
            if !doses.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: Space.s2) {
                        ForEach(doses) { dose in
                            if let item = app.records.items[dose.itemID] { StatusTag(words(for: dose, of: item), icon: "checkmark", tone: .plain) }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
            }
            if canChange {
                Button("Add a dose from this photo") { app.addDose(from: photo) }.buttonStyle(.wide(.onDeep))
            }
        }
        // Any larger, and the bar takes the room of the photo the owner came to read.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .frame(maxWidth: 600, alignment: .leading)
        .padding(.horizontal, Space.s5)
        .padding(.vertical, Space.s3)
        .frame(maxWidth: .infinity)
        .background(Color.inkDeep)
    }

    private func words(for dose: Dose, of item: TrackedItem) -> Text {
        if item.isLicence, let end = dose.nextDue { return Text("\(item.title), until \(end.short)") }
        return Text("\(item.title), \(dose.given.short)")
    }

    // MARK: Changing

    private func menu(_ photo: BookletPhoto, _ all: [BookletPhoto]) -> some View {
        let isLicence = app.records.note(on: photo) == .licence
        return Menu("More", systemImage: "ellipsis.circle") {
            if !isLicence {
                Button(photo.isDone ? "Mark as not done" : "Mark as done", systemImage: photo.isDone ? "circle" : "checkmark.circle") {
                    var changed = photo
                    changed.isDone.toggle()
                    save([.savePhoto(changed)])
                }
            }
            if !isLicence, let dose = start.dose.flatMap({ app.records.doses[$0] }), dose.photo == photo.id {
                Button("Remove from the dose of \(dose.given.long)", systemImage: "minus.circle") {
                    var changed = dose
                    changed.photo = nil
                    save([.saveDose(changed)])
                }
            }
            Button("Delete photo", systemImage: "trash", role: .destructive) { isDeleting = true }
        }
        // Not a confirmation dialog: that one is see-through, and red on the deep background is hard to read.
        .alert("Delete this photo?", isPresented: $isDeleting) {
            Button("Cancel", role: .cancel) {}
            Button("Delete photo", role: .destructive) { delete(photo, all) }
        } message: {
            isLicence ? Text("The licence itself stays. You cannot get the photo back.") : app.records.doses(from: photo.id).isEmpty ? Text("You cannot get it back.") : Text("Its doses stay in the booklet. You cannot get the photo back.")
        }
    }

    private func delete(_ photo: BookletPhoto, _ all: [BookletPhoto]) {
        let place = all.firstIndex(of: photo) ?? 0
        let next = all.dropFirst(place + 1).first ?? all.prefix(place).last
        save([.deletePhoto(photo.id)]) { if let next { shown = next.id } else { dismiss() } }
    }

    private func save(_ changes: [Records.Change], then done: @escaping () -> Void = {}) {
        Task {
            do {
                try await app.save(changes)
                done()
            } catch { saveFailed = true }
        }
    }
}

private struct WholePage: View {
    let id: UUID
    @Binding var missing: Set<UUID>
    @Binding var pages: Set<UUID>
    let label: Text
    @Environment(AppModel.self) private var app
    @State private var photo: CGImage?

    var body: some View {
        ZStack {
            if let photo { ZoomPhoto(photo).accessibilityElement().accessibilityLabel(label) } else if missing.contains(id) { MissingPhoto() } else { ProgressView().tint(.onDeep) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            photo = await app.photos.page(id)
            guard let photo else { return _ = missing.insert(id) }
            if StickerCut.isWorthIt(width: photo.width, height: photo.height) { pages.insert(id) }
        }
        // Thirty of these at once would fill the phone's memory.
        .onDisappear { photo = nil }
    }
}
