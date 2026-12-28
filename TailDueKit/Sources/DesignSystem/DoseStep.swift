import SwiftUI

/// An older dose on the line below its sticker. The line leads to the one before it.
public struct DoseStep<Photo: View>: View {
    let title: Text
    let detail: Text
    let continues: Bool
    let photo: Photo
    @Environment(\.dynamicTypeSize) private var textSize

    public init(title: Text, detail: Text, continues: Bool, @ViewBuilder photo: () -> Photo) {
        (self.title, self.detail, self.continues, self.photo) = (title, detail, continues, photo())
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(spacing: 0) {
                Image(systemName: "checkmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.onInk)
                    .frame(width: 44, height: 44)
                    .background(Color.ink, in: .circle)
                if continues { Rectangle().fill(Color.lineStrong).frame(width: 2) }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                VStack(alignment: .leading, spacing: 2) {
                    title.font(.figure).foregroundStyle(Color.text)
                    detail.font(.detail).foregroundStyle(Color.textQuiet)
                }
                .accessibilityElement(children: .combine)
                // Beside a very large date it would leave too little room for the month.
                if textSize.isAccessibilitySize { photo }
            }
            .frame(minHeight: 44, alignment: .center)
            .padding(.bottom, continues ? Space.s5 : 0)
            Spacer(minLength: 0)
            if !textSize.isAccessibilitySize { photo }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
