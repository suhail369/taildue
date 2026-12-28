import SwiftUI

/// An older dose on the line below its sticker. The line leads to the one before it.
public struct DoseStep: View {
    let title: Text
    let detail: Text
    let continues: Bool

    public init(title: Text, detail: Text, continues: Bool) {
        (self.title, self.detail, self.continues) = (title, detail, continues)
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
                title.font(.figure).foregroundStyle(Color.text)
                detail.font(.detail).foregroundStyle(Color.textQuiet)
            }
            .frame(minHeight: 44, alignment: .center)
            .padding(.bottom, continues ? Space.s5 : 0)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}
