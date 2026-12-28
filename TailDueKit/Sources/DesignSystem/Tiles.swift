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

    public func makeBody(configuration: Configuration) -> some View { Face(isOn: isOn, alignment: alignment, configuration: configuration) }

    private struct Face: View {
        let isOn: Bool
        let alignment: Alignment
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .padding(Space.s2)
                .frame(maxWidth: .infinity, minHeight: 60, maxHeight: .infinity, alignment: alignment)
                .foregroundStyle(!isEnabled ? Color.textQuiet : isOn ? .onInk : .ink)
                .background(!isEnabled ? Color.panel : isOn ? .ink : .inkSoft, in: .rect(cornerRadius: Radius.md))
                .overlay(alignment: .topTrailing) {
                    if isOn { Image(systemName: "checkmark.circle.fill").imageScale(.small).foregroundStyle(Color.onInk).padding(6).accessibilityHidden(true) }
                }
                .contentShape(.rect)
                .opacity(configuration.isPressed ? 0.7 : 1)
        }
    }
}

extension ButtonStyle where Self == TileStyle {
    public static func tile(isOn: Bool, alignment: Alignment = .center) -> TileStyle { TileStyle(isOn: isOn, alignment: alignment) }
}
