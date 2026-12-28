import DesignSystem
import SwiftUI

/// Something to look at closely: a sticker, or a page of the PDF.
struct LargePicture: Identifiable {
    let id = UUID()
    let title: Text
    let detail: Text?
    let load: () async -> CGImage?
}

struct LargePictureView: View {
    let picture: LargePicture
    @Environment(\.dismiss) private var dismiss
    @State private var image: CGImage?
    @State private var isMissing = false

    var body: some View {
        NavigationStack {
            ZStack {
                if let image { ZoomPhoto(image).accessibilityElement().accessibilityLabel(picture.title) } else if isMissing { MissingPhoto() } else { ProgressView().tint(.onDeep) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: Space.s1) {
                    picture.title.font(.rowTitle)
                    picture.detail?.font(.detail)
                }
                .multilineTextAlignment(.center)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .padding(Space.s4)
                .frame(maxWidth: .infinity)
                .background(Color.inkDeep)
            }
            .deepScreen()
            .toolbar { ToolbarItem(placement: .primaryAction) { Button("Close", systemImage: "xmark") { dismiss() } } }
        }
        .tint(.onDeep)
        .task {
            image = await picture.load()
            isMissing = image == nil
        }
    }
}
