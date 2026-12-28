import SwiftUI

/// One step on the line of doses: the next one, or one that was given. A line leads to the step below it.
public struct DoseStep: View {
    public enum Kind { case next, given }
    let kind: Kind
    let title: Text
    let detail: Text
    let continues: Bool

    public init(_ kind: Kind, title: Text, detail: Text, continues: Bool = false) {
        (self.kind, self.title, self.detail, self.continues) = (kind, title, detail, continues)
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(spacing: 0) {
                node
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

    private var node: some View {
        Image(systemName: kind == .given ? "checkmark" : "calendar")
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(kind == .given ? Color.onInk : .ink)
            .frame(width: 44, height: 44)
            .background(kind == .given ? Color.ink : .ground, in: .circle)
            .overlay { if kind == .next { Circle().strokeBorder(Color.ink, lineWidth: 2.5) } }
    }
}
