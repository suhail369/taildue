import SwiftUI

/// A full-width button. One `main` per screen.
public struct WideButtonStyle: ButtonStyle {
    public enum Kind {
        case main, second, quiet, danger, onDeep, quietOnDeep
        /// On a colour the owner mixed, where our own button colour might disappear.
        case on(fill: Color, text: Color)
    }
    let kind: Kind

    public func makeBody(configuration: Configuration) -> some View { Face(kind: kind, configuration: configuration) }

    private struct Face: View {
        let kind: Kind
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.rowTitle)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: Space.buttonHeight)
                .padding(.horizontal, Space.s4)
                .foregroundStyle(isEnabled ? text : .textQuiet)
                .background(isEnabled || fill == .clear ? fill : .panel, in: .rect(cornerRadius: Radius.md))
                .contentShape(.rect)
                .opacity(configuration.isPressed ? 0.7 : 1)
        }

        private var text: Color {
            switch kind {
            case .main: .onInk
            case .second, .quiet: .ink
            case .danger: .overdue
            case .onDeep: .inkDeep
            case .quietOnDeep: .onDeep
            case .on(_, let text): text
            }
        }

        private var fill: Color {
            switch kind {
            case .main: .ink
            case .second: .inkSoft
            case .danger: .overdueSoft
            case .onDeep: .onDeep
            case .quiet, .quietOnDeep: .clear
            case .on(let fill, _): fill
            }
        }
    }
}

extension ButtonStyle where Self == WideButtonStyle {
    public static func wide(_ kind: WideButtonStyle.Kind = .main) -> WideButtonStyle { WideButtonStyle(kind: kind) }
}

/// A short choice. The chosen one also gets a tick, so it does not rely on colour.
public struct ChipStyle: ButtonStyle {
    let isOn: Bool
    let onCard: Bool

    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.s1) {
            if isOn { Image(systemName: "checkmark").imageScale(.small).accessibilityHidden(true) }
            configuration.label
        }
        .font(.system(.subheadline, design: .rounded, weight: .semibold))
        .padding(.horizontal, Space.s4)
        .padding(.vertical, 10)
        .frame(minHeight: Space.target)
        .foregroundStyle(isOn ? Color.onInk : .ink)
        .background(isOn ? Color.ink : onCard ? .surface : .inkSoft, in: .rect(cornerRadius: 22))
        .contentShape(.rect)
        .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == ChipStyle {
    public static func chip(isOn: Bool = false, onCard: Bool = false) -> ChipStyle { ChipStyle(isOn: isOn, onCard: onCard) }
}

/// Puts chips next to each other and starts a new line when they no longer fit.
public struct ChipRows: Layout {
    let isCentred: Bool

    public init(isCentred: Bool = false) { self.isCentred = isCentred }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let spots = spots(for: subviews, width: proposal.width ?? .infinity)
        return CGSize(width: proposal.width ?? spots.map(\.maxX).max() ?? 0, height: spots.map(\.maxY).max() ?? 0)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, spot) in zip(subviews, spots(for: subviews, width: bounds.width)) {
            view.place(at: CGPoint(x: bounds.minX + spot.minX, y: bounds.minY + spot.minY), proposal: ProposedViewSize(spot.size))
        }
    }

    private func spots(for subviews: Subviews, width: CGFloat) -> [CGRect] {
        var spots: [CGRect] = [], x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, lineStart = 0
        func endLine() {
            let free = width - (spots.last?.maxX ?? 0)
            if isCentred, free > 0, free.isFinite { for index in lineStart..<spots.count { spots[index].origin.x += free / 2 } }
            lineStart = spots.count
        }
        for view in subviews {
            let ideal = view.sizeThatFits(.unspecified)
            let size = ideal.width > width ? view.sizeThatFits(ProposedViewSize(width: width, height: nil)) : ideal
            if x > 0, x + size.width > width {
                endLine()
                (x, y, lineHeight) = (0, y + lineHeight + Space.s2, 0)
            }
            spots.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + Space.s2
            lineHeight = max(lineHeight, size.height)
        }
        endLine()
        return spots
    }
}
