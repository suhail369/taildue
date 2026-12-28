import SwiftUI

/// An icon in a circle, the size of a small pet badge.
public struct SymbolBadge: View {
    let symbol: String
    let color: Color
    let fill: Color
    @ScaledMetric(relativeTo: .headline) private var side = 40.0

    public init(_ symbol: String, color: Color, fill: Color) { (self.symbol, self.color, self.fill) = (symbol, color, fill) }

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
