import SwiftUI

/// An older dose on the line below its sticker. The line leads to the one before it.
public struct DoseStep<Photo: View>: View {
    let title: Text
    let details: [Text]
    let continues: Bool
    let open: (() -> Void)?
    let photo: Photo
    @Environment(\.dynamicTypeSize) private var textSize

    /// Without `open` it can only be read.
    public init(title: Text, details: [Text], continues: Bool, open: (() -> Void)? = nil, @ViewBuilder photo: () -> Photo) {
        (self.title, self.details, self.continues, self.open, self.photo) = (title, details, continues, open, photo())
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(spacing: 0) {
                Image(systemName: "checkmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.onInk)
                    .frame(width: 44, height: 44)
                    .background(Color.action, in: .circle)
                if continues { Rectangle().fill(Color.lineStrong).frame(width: 2) }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                if let open { Button(action: open) { Opening { words } }.buttonStyle(.plain) } else { words }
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

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            title.font(.figure).foregroundStyle(Color.text)
            ForEach(details.indices, id: \.self) { details[$0].font(.detail).foregroundStyle(Color.textQuiet) }
        }
        .multilineTextAlignment(.leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
