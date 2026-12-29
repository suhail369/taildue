import SwiftUI

/// An icon in a circle, the size of a small pet badge.
public struct SymbolBadge: View {
    let symbol: String
    let color: Color
    let fill: Color
    @ScaledMetric(relativeTo: .headline) private var side = 40.0

    public init(_ symbol: String, color: Color, fill: Color) { (self.symbol, self.color, self.fill) = (symbol, color, fill) }

    /// On one of the soft colours that text can be read on.
    public init(_ symbol: String, on fill: Color) { self.init(symbol, color: .text, fill: fill) }

    public var body: some View {
        let side = min(side, 90)
        Image(systemName: symbol)
            .font(.system(size: side * 0.45, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: side, height: side)
            .background(fill, in: .circle)
            .accessibilityHidden(true)
    }
}

/// The title of a card with its own icon and colour, so that it is found again without reading.
public struct IconTitle: View {
    let title: Text
    let symbol: String
    let fill: Color

    public init(_ title: Text, _ symbol: String, on fill: Color) { (self.title, self.symbol, self.fill) = (title, symbol, fill) }

    public var body: some View { Labelled(badge: SymbolBadge(symbol, on: fill)) { title.font(.cardTitle).accessibilityAddTraits(.isHeader) } }
}
