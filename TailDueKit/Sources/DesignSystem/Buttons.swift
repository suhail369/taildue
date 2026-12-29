import SwiftUI

/// A full-width button. One `main` per screen.
public struct WideButtonStyle: ButtonStyle {
    public enum Kind {
        case main, second, quiet, danger, onDeep
    }
    let kind: Kind

    public func makeBody(configuration: Configuration) -> some View { Face(kind: kind, configuration: configuration) }

    private struct Face: View {
        let kind: Kind
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.button), isFlat = !isEnabled || fill == .clear
            configuration.label
                .font(.rowTitle)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: Space.buttonHeight)
                .padding(.horizontal, Space.s3)
                .foregroundStyle(isEnabled ? text : .textQuiet)
                .background(isEnabled || fill == .clear ? fill : .panel, in: shape)
                // Pressing it pushes it down onto its edge.
                .offset(y: configuration.isPressed && !isFlat ? edgeHeight : 0)
                .background { if !isFlat { shape.fill(edge).offset(y: edgeHeight) } }
                .padding(.bottom, isFlat ? 0 : edgeHeight)
                .contentShape(.rect)
                .opacity(configuration.isPressed && isFlat ? 0.7 : 1)
        }

        private let edgeHeight: CGFloat = 4

        private var edge: Color {
            switch kind {
            case .main: .actionEdge
            case .second: .inkSoftEdge
            default: fill.mix(with: .black, by: 0.2)
            }
        }

        private var text: Color {
            switch kind {
            case .main: .onInk
            case .second, .quiet: .ink
            case .danger: .overdue
            case .onDeep: .inkDeep
            }
        }

        private var fill: Color {
            switch kind {
            case .main: .action
            case .second: .inkSoft
            case .danger: .overdueSoft
            case .onDeep: .onDeep
            case .quiet: .clear
            }
        }
    }
}

extension ButtonStyle where Self == WideButtonStyle {
    public static func wide(_ kind: WideButtonStyle.Kind = .main) -> WideButtonStyle { WideButtonStyle(kind: kind) }
}

/// Two buttons of the same width beside each other. When the words of one need more room it gets more, and when there is not enough they go below each other.
public struct ButtonPair: Layout {
    public init() {}

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let spots = spots(for: subviews, width: proposal.width ?? 320)
        return CGSize(width: proposal.width ?? 320, height: spots.map(\.maxY).max() ?? 0)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, spot) in zip(subviews, spots(for: subviews, width: bounds.width)) {
            view.place(at: CGPoint(x: bounds.minX + spot.minX, y: bounds.minY + spot.minY), proposal: ProposedViewSize(spot.size))
        }
    }

    private func spots(for subviews: Subviews, width: CGFloat) -> [CGRect] {
        let gap = Space.s2, needed = subviews.map { $0.sizeThatFits(.unspecified).width.rounded(.up) }
        let half = (width - gap) / 2
        guard subviews.count == 2, needed[0] + needed[1] + gap <= width else {
            var y: CGFloat = 0
            return subviews.map { view in
                let spot = CGRect(x: 0, y: y, width: width, height: view.sizeThatFits(ProposedViewSize(width: width, height: nil)).height)
                y = spot.maxY + gap
                return spot
            }
        }
        let first = needed[0] > half ? needed[0] : needed[1] > half ? width - gap - needed[1] : half
        let widths = [first, width - gap - first]
        let height = zip(subviews, widths).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
        return [CGRect(x: 0, y: 0, width: widths[0], height: height), CGRect(x: first + gap, y: 0, width: widths[1], height: height)]
    }
}

/// A short choice. The chosen one also gets a tick, so it does not rely on colour.
public struct ChipStyle: ButtonStyle {
    let isOn: Bool
    let onCard: Bool
    /// Takes all the width it gets.
    let isWide: Bool

    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.s1) {
            if isOn { Image(systemName: "checkmark").imageScale(.small).accessibilityHidden(true) }
            configuration.label
        }
        .font(.system(.subheadline, design: .rounded, weight: .semibold))
        .padding(.horizontal, Space.s4)
        .padding(.vertical, 10)
        .frame(maxWidth: isWide ? .infinity : nil, minHeight: Space.target)
        .foregroundStyle(isOn ? Color.onInk : .ink)
        .background(isOn ? Color.action : onCard ? .surface : .inkSoft, in: .rect(cornerRadius: Radius.tile))
        .contentShape(.rect)
        .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == ChipStyle {
    public static func chip(isOn: Bool = false, onCard: Bool = false, isWide: Bool = false) -> ChipStyle { ChipStyle(isOn: isOn, onCard: onCard, isWide: isWide) }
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
