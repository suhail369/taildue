import SwiftUI

/// A day as a leaf of a calendar. The year is not on it, so it only stands beside words that say when.
public struct CalendarLeaf: View {
    let month: String
    let day: String
    @ScaledMetric(relativeTo: .headline) private var width = 48.0

    public init(month: String, day: String) { (self.month, self.day) = (month, day) }

    public var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: month).font(.system(.caption2, design: .rounded, weight: .heavy)).foregroundStyle(Color.onInk)
                .frame(maxWidth: .infinity).padding(.vertical, 2).background(Color.leafTop)
            Text(verbatim: day).font(.cardTitle.monospacedDigit()).foregroundStyle(Color.onPaper).padding(.vertical, 2)
        }
        .frame(width: min(width, 96))
        .background(Color.paper)
        .clipShape(.rect(cornerRadius: Radius.sm))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        // One thing, so that a label from outside is not said once for the month and once for the day.
        .accessibilityElement(children: .ignore)
    }
}

/// One fact on a pet's page, on a colour of its own.
public struct FactTile: View {
    let symbol: String
    let value: Text
    let label: Text
    let fill: Color

    public init(_ symbol: String, value: Text, label: Text, fill: Color) { (self.symbol, self.value, self.label, self.fill) = (symbol, value, label, fill) }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Image(systemName: symbol).font(.title3.weight(.bold)).accessibilityHidden(true)
            value.font(.rowTitle)
            label.font(.footnote)
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(Color.text)
        .padding(Space.s3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(fill, in: .rect(cornerRadius: Radius.tile))
        .contentShape(.rect)
    }
}

/// Facts of the same height beside each other, or below each other when the text is very large.
public struct FactRow<Content: View>: View {
    let content: Content
    @Environment(\.dynamicTypeSize) private var textSize

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s2))
        layout { content }.fixedSize(horizontal: false, vertical: true)
    }
}
