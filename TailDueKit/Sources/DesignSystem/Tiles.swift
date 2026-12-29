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
        LazyVGrid(columns: [GridItem(.adaptive(minimum: min(narrowest, 280)), spacing: Space.s2)], spacing: Space.s2) { content }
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
