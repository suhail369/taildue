import DesignSystem
import Domain
import SwiftUI

/// The booklet photo stays in view while the owner types from it.
struct PagePanel: View {
    let id: UUID
    let height: CGFloat
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var photo: CGImage?
    @State private var isMissing = false

    var body: some View {
        Color.inkDeep
            .overlay {
                // With very large text the panel scrolls with the page, and scrolling inside it as well would be confusing.
                if let photo { ZoomPhoto(photo, fills: !textSize.isAccessibilitySize) } else if isMissing { MissingPhoto() } else { ProgressView().tint(.onDeep) }
            }
            .frame(height: height)
            .clipped()
            .accessibilityElement()
            .accessibilityLabel(Text("Booklet photo"))
            .task(id: id) {
                photo = await app.photos.page(id)
                isMissing = photo == nil
            }
    }
}

/// Holds the photo at the top while the questions below it scroll. With very large text there is no room for that, and it scrolls with the page.
struct PageAbove: ViewModifier {
    let id: UUID?
    @Environment(\.dynamicTypeSize) private var textSize
    /// The height without the keyboard. The photo gives way to it, so the text field stays in view on a small phone too.
    @State private var room: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .top, spacing: 0) {
                if let id, !textSize.isAccessibilitySize {
                    PagePanel(id: id, height: min(210, max(100, room - 200))).background(Color.ground, ignoresSafeAreaEdges: .top)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { room = $0 }
    }
}

/// The record is there, but its file did not come along with a backup.
struct MissingPhoto: View {
    var body: some View {
        VStack(spacing: Space.s2) {
            Image(systemName: "photo.badge.exclamationmark").font(.largeTitle).accessibilityHidden(true)
            Text("This photo is missing. It was not in the backup.").multilineTextAlignment(.center)
        }
        .foregroundStyle(Color.onDeep)
        .padding(Space.s5)
    }
}

/// Offers a photo while nothing is chosen yet.
struct PhotoOffer: View {
    let title: Text
    let detail: Text?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Labelled(badge: SymbolBadge("photo.badge.plus", color: .ink, fill: .inkSoft)) {
                title.font(.rowTitle)
                detail?.font(.detail).foregroundStyle(Color.textQuiet)
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}
