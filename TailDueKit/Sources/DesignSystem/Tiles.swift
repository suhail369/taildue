import SwiftUI

/// Choices of equal size, as many beside each other as fit. With very large text there is one per line.
public struct TileGrid<Content: View>: View {
    @ScaledMetric private var narrowest: CGFloat
    let content: Content

    public init(narrowest: CGFloat, @ViewBuilder content: () -> Content) {
        _narrowest = ScaledMetric(wrappedValue: narrowest, relativeTo: .subheadline)
        self.content = content()
    }

    public var body: some View {
        TileRows(narrowest: min(narrowest, 280)) { content }
    }
}

/// Every tile is measured. A lazy grid only guesses the height of what is out of sight. With very large text the guess is far off,
/// and the page jumped away from under the owner's finger at the first change.
private struct TileRows: Layout {
    let narrowest: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        return CGSize(width: width, height: spots(for: subviews, width: width).last?.maxY ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, spot) in zip(subviews, spots(for: subviews, width: bounds.width)) {
            view.place(at: CGPoint(x: bounds.minX + spot.minX, y: bounds.minY + spot.minY), proposal: ProposedViewSize(spot.size))
        }
    }

    /// All of one width, and in a row all as high as the highest.
    private func spots(for subviews: Subviews, width: CGFloat) -> [CGRect] {
        let gap = Space.s2, columns = max(Int((width + gap) / (narrowest + gap)), 1)
        let tile = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
        var spots: [CGRect] = [], y: CGFloat = 0
        for start in stride(from: 0, to: subviews.count, by: columns) {
            let row = subviews[start..<min(start + columns, subviews.count)]
            let height = row.map { $0.sizeThatFits(ProposedViewSize(width: tile, height: nil)).height }.max() ?? 0
            spots += (0..<row.count).map { CGRect(x: CGFloat($0) * (tile + gap), y: y, width: tile, height: height) }
            y += height + gap
        }
        return spots
    }
}

/// A larger choice, with room for a picture or a second line. The chosen one also gets a tick.
public struct TileStyle: ButtonStyle {
    let isOn: Bool
    let alignment: Alignment
    /// Possible, but rarely what the owner wants.
    let isQuiet: Bool
    /// A soft colour of its own, for something that opens at once instead of being chosen.
    let fill: Color?

    public func makeBody(configuration: Configuration) -> some View { Face(isOn: isOn, alignment: alignment, isQuiet: isQuiet, fill: fill, configuration: configuration) }

    private struct Face: View {
        let isOn: Bool
        let alignment: Alignment
        let isQuiet: Bool
        let fill: Color?
        let configuration: Configuration

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.md)
            configuration.label
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .padding(Space.s2)
                .frame(maxWidth: .infinity, minHeight: 60, maxHeight: .infinity, alignment: alignment)
                .foregroundStyle(isOn ? Color.onInk : isQuiet ? .textQuiet : .text)
                .background(isOn ? Color.action : isQuiet ? .panel : fill ?? .surface, in: shape)
                .overlay { if !isOn, !isQuiet, fill == nil { shape.strokeBorder(Color.lineStrong, lineWidth: 1.5) } }
                .overlay(alignment: .topTrailing) {
                    // It stays small, because next to larger text it would cover the last letter.
                    if isOn { Image(systemName: "checkmark.circle.fill").imageScale(.small).dynamicTypeSize(...DynamicTypeSize.large).foregroundStyle(Color.onInk).padding(Space.s1).accessibilityHidden(true) }
                }
                .contentShape(.rect)
                .opacity(configuration.isPressed ? 0.7 : 1)
        }
    }
}

extension ButtonStyle where Self == TileStyle {
    public static func tile(isOn: Bool, alignment: Alignment = .center, isQuiet: Bool = false, fill: Color? = nil) -> TileStyle { TileStyle(isOn: isOn, alignment: alignment, isQuiet: isQuiet, fill: fill) }
}
