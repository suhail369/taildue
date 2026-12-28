import DesignSystem
import Domain
import PhotosUI
import SwiftUI

/// The photographed booklet on the pet's page.
struct BookletSection: View {
    let pet: Pet
    @Environment(AppModel.self) private var app
    @State private var adder = BookletAdder()
    @State private var chosen: [PhotosPickerItem] = []
    @ScaledMetric(relativeTo: .footnote) private var width = 108.0

    private var isHere: Bool { pet.archived == nil }

    var body: some View {
        let photos = app.records.booklet(of: pet.id)
        // An archived pet's booklet can be looked at. Without photos there is nothing to see.
        if isHere || !photos.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Booklet photos").font(.cardTitle).accessibilityAddTraits(.isHeader)
                if photos.isEmpty {
                    Text("Keep the paper booklet on your phone. Take photos of the pages with the Camera app, then add them here.").foregroundStyle(Color.textQuiet)
                } else {
                    strip(photos)
                }
                AdderNote(state: adder.state)
                if isHere {
                    PhotosPicker(selection: $chosen, maxSelectionCount: PhotoChoice.most, selectionBehavior: .ordered, matching: .images) {
                        Label("Add photos", systemImage: "photo.badge.plus")
                    }
                    .buttonStyle(.chip())
                }
            }
            .onChange(of: chosen) { _, items in
                adder.add(items, to: pet.id, app: app)
                chosen = []
            }
        }
    }

    private func strip(_ photos: [BookletPhoto]) -> some View {
        let width = min(width, 220)
        return ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Space.s3) {
                ForEach(photos) { photo in
                    let note = app.records.note(on: photo)
                    NavigationLink(value: OpenPhoto(photo: photo.id)) {
                        VStack(alignment: .leading, spacing: Space.s2) {
                            SmallPage(id: photo.id).frame(width: width, height: width * 4 / 3)
                            note.label.font(.footnote).foregroundStyle(Color.textQuiet).multilineTextAlignment(.leading)
                        }
                        .frame(width: width, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Booklet photo \((photos.firstIndex(of: photo) ?? 0) + 1) of \(photos.count)"))
                    .accessibilityValue(note.text)
                    .accessibilityAddTraits(.isButton)
                }
            }
        }
        .scrollIndicators(.hidden)
        // The row runs on to the edges of the screen, which shows that there is more.
        .scrollClipDisabled()
    }
}
