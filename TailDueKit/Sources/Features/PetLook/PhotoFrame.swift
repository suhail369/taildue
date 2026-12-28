import DesignSystem
import Domain
import SwiftUI

/// The owner moves and zooms a photo until the pet fills the round window. Only that part is kept.
struct PhotoFrame: View {
    let picture: OpenPicture
    let use: (PhotoCrop) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var crop: PhotoCrop

    init(picture: OpenPicture, use: @escaping (PhotoCrop) -> Void) {
        (self.picture, self.use) = (picture, use)
        _crop = State(initialValue: picture.crop)
    }

    var body: some View {
        NavigationStack {
            FramedPhoto(picture.image, shown: shown, closest: crop.closest) { place in
                crop.show(x: place.minX * crop.width, y: place.minY * crop.height, side: place.width * crop.width)
            }
            .accessibilityElement()
            .accessibilityLabel(Text("The part of the photo that is shown"))
            .accessibilityActions {
                Button("Show more of the top") { crop.move(down: -0.2) }
                Button("Show more of the bottom") { crop.move(down: 0.2) }
                Button("Show more of the left") { crop.move(right: -0.2) }
                Button("Show more of the right") { crop.move(right: 0.2) }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { bar }
            .deepScreen()
            .pageTitle("Move and zoom")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .tint(.onDeep)
    }

    private var shown: CGRect {
        CGRect(x: crop.x / crop.width, y: crop.y / crop.height, width: crop.side / crop.width, height: crop.side / crop.height)
    }

    private var bar: some View {
        VStack(spacing: Space.s4) {
            // A small photo would only get blurred.
            if crop.closest > 1 {
                Slider(value: Binding(get: { crop.zoom }, set: { crop.zoom(to: $0) }), in: 1...crop.closest) { Text("Zoom") } minimumValueLabel: {
                    Image(systemName: "minus.magnifyingglass").accessibilityHidden(true)
                } maximumValueLabel: {
                    Image(systemName: "plus.magnifyingglass").accessibilityHidden(true)
                }
            }
            Button("Use this photo") { use(crop) }.buttonStyle(.wide(.onDeep))
        }
        // The page is deep in light too, and the track of the slider has to show on it.
        .environment(\.colorScheme, .dark)
        // Any larger, and the photo has no room.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .frame(maxWidth: 600)
        .padding(.horizontal, Space.s5)
        .padding(.vertical, Space.s4)
        .frame(maxWidth: .infinity)
        .background(Color.inkDeep)
    }
}
