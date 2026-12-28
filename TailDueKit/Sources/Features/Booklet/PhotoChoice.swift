import DesignSystem
import Domain
import PhotosUI
import SwiftUI

/// Which photo belongs to a dose: one that is in the booklet already, or a new one from the photo library.
/// With an empty booklet the phone's own picker opens at once.
struct PhotoChoice: ViewModifier {
    /// More than any booklet has pages.
    static let most = 30

    @Binding var isOpen: Bool
    let pet: UUID
    let current: UUID?
    let limit: Int
    let adder: BookletAdder
    let choose: (UUID?) -> Void
    @Environment(AppModel.self) private var app
    @State private var chosen: [PhotosPickerItem] = []

    private func isOpen(withPhotos: Bool) -> Binding<Bool> {
        Binding { isOpen && app.records.booklet(of: pet).isEmpty != withPhotos } set: { isOpen = $0 }
    }

    func body(content: Content) -> some View {
        content
            .photosPicker(isPresented: isOpen(withPhotos: false), selection: $chosen, maxSelectionCount: limit, selectionBehavior: .ordered, matching: .images)
            .sheet(isPresented: isOpen(withPhotos: true)) {
                ChoiceSheet(photos: app.records.booklet(of: pet), current: current, limit: limit, chosen: $chosen) { choose($0); isOpen = false }
                    .holdsTheScreen()
                    .environment(app)
                    .tint(.ink)
                    .foregroundStyle(Color.text)
            }
            .onChange(of: chosen) { _, items in
                guard !items.isEmpty else { return }
                (chosen, isOpen) = ([], false)
                adder.add(items, to: pet, app: app) { if let first = $0.first { choose(first) } }
            }
    }
}

extension View {
    /// `limit` is how many new photos can be added at once. The first of them is the chosen one.
    func photoChoice(isOpen: Binding<Bool>, for pet: UUID, current: UUID?, limit: Int = 1, adder: BookletAdder, choose: @escaping (UUID?) -> Void) -> some View {
        modifier(PhotoChoice(isOpen: isOpen, pet: pet, current: current, limit: limit, adder: adder, choose: choose))
    }
}

private struct ChoiceSheet: View {
    let photos: [BookletPhoto]
    let current: UUID?
    let limit: Int
    @Binding var chosen: [PhotosPickerItem]
    let choose: (UUID?) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: Space.s3)], spacing: Space.s3) {
                    ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                        let isOn = photo.id == current
                        Button { choose(photo.id) } label: {
                            SmallPage(id: photo.id)
                                .aspectRatio(3 / 4, contentMode: .fit)
                                .overlay(alignment: .topTrailing) {
                                    if isOn { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.onInk, Color.ink).padding(Space.s2) }
                                }
                                .overlay { if isOn { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.ink, lineWidth: 3) } }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Booklet photo \(index + 1) of \(photos.count)"))
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
                .page()
            }
            .background(Color.ground)
            .navigationTitle("Choose a photo")
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .bottomBar {
                PhotosPicker(selection: $chosen, maxSelectionCount: limit, selectionBehavior: .ordered, matching: .images) { Text("Choose from the photo library") }
                    .buttonStyle(.wide(.second))
                if current != nil { Button("No photo") { choose(nil) }.buttonStyle(.wide(.quiet)) }
            }
        }
    }
}
