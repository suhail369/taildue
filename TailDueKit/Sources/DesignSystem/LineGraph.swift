import SwiftUI

/// One line over time. It takes places and finished words, and does not know what was measured.
/// Places run from 0 to 1, from the left and from the bottom.
public struct LineGraph: View {
    public struct Point {
        let x: Double, y: Double, isAfterGap: Bool, hasDot: Bool, label: Text?
        public init(x: Double, y: Double, isAfterGap: Bool, hasDot: Bool, label: Text?) { (self.x, self.y, self.isAfterGap, self.hasDot, self.label) = (x, y, isAfterGap, hasDot, label) }
    }

    /// A number at the side or a date below.
    public struct Mark {
        let at: Double, text: Text
        public init(at: Double, _ text: Text) { (self.at, self.text) = (at, text) }
    }

    let points: [Point]
    let chosen: Int?
    let unit: Text
    let side: [Mark]
    let below: [Mark]
    let tap: (Double) -> Void
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .caption) private var line = 16.0
    @State private var width = 0.0

    /// Between the lowest and the highest line.
    private let height = 150.0
    /// Keeps half a dot free at both ends.
    private let inset = 9.0

    public init(points: [Point], chosen: Int?, unit: Text, side: [Mark], below: [Mark], tap: @escaping (Double) -> Void) {
        (self.points, self.chosen, self.unit, self.side, self.below, self.tap) = (points, chosen, unit, side, below, tap)
    }

    /// Very large numbers would leave no room for the line. The page then says everything in words.
    private var hasMarks: Bool { !textSize.isAccessibilitySize }

    public var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            if hasMarks { unit.frame(height: line).padding(.bottom, line / 2 + Space.s1) }
            HStack(alignment: .top, spacing: Space.s2) {
                VStack(spacing: 0) {
                    plot
                    if hasMarks {
                        AlongLayout(inset: inset) { ForEach(below.indices, id: \.self) { below[$0].text.fixedSize().layoutValue(key: Place.self, value: below[$0].at) } }
                            // A label under the lowest point needs this room.
                            .padding(.top, points.contains { $0.label != nil } ? line * 1.5 : Space.s2)
                    }
                }
                if hasMarks { numbers }
            }
        }
        .font(.caption.weight(.semibold).monospacedDigit())
        .foregroundStyle(Color.textQuiet)
        .contentShape(.rect)
        // Anywhere in the column of a point, because the dot itself is too small to hit.
        .gesture(SpatialTapGesture().onEnded { if width > inset * 2 { tap(($0.location.x - inset) / (width - inset * 2)) } })
    }

    private var numbers: some View {
        ZStack(alignment: .topTrailing) {
            ForEach(side.indices, id: \.self) { side[$0].text.fixedSize().frame(height: line).offset(y: y(side[$0].at) - line / 2) }
        }
    }

    private var plot: some View {
        GeometryReader { space in
            let spots = points.map { CGPoint(x: inset + $0.x * (space.size.width - inset * 2), y: y($0.y)) }
            ZStack {
                Path { path in
                    for mark in side { path.addLines([CGPoint(x: 0, y: y(mark.at)), CGPoint(x: space.size.width, y: y(mark.at))]) }
                }
                .stroke(Color.line, lineWidth: 1)
                Path { path in
                    for index in spots.indices.dropFirst() where points[index].isAfterGap { path.addLines([spots[index - 1], spots[index]]) }
                }
                .stroke(Color.lineStrong, style: DottedLine.style)
                Path { path in
                    for index in spots.indices { if index == 0 || points[index].isAfterGap { path.move(to: spots[index]) } else { path.addLine(to: spots[index]) } }
                }
                .stroke(Color.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                if let chosen, spots.indices.contains(chosen) {
                    Path { $0.addLines([CGPoint(x: spots[chosen].x, y: 0), CGPoint(x: spots[chosen].x, y: height)]) }.stroke(Color.lineStrong, lineWidth: 1)
                }
                ForEach(spots.indices, id: \.self) { index in
                    if points[index].hasDot || index == chosen {
                        let size = index == chosen ? 20.0 : 14.0
                        Circle().fill(Color.ink).strokeBorder(Color.surface, lineWidth: 2).frame(width: size, height: size).position(spots[index])
                    }
                }
                if hasMarks { labels(spots) }
            }
        }
        .frame(height: height)
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
    }

    /// The higher of two neighbours has its label above it and the lower one below, so the line never runs through one.
    private func labels(_ spots: [CGPoint]) -> some View {
        ForEach(spots.indices, id: \.self) { index in
            if let label = points[index].label {
                let other = points[index == 0 ? 1 : index - 1].y, isAbove = index == 0 ? points[index].y >= other : points[index].y > other, isRight = points[index].x > 0.5
                label.font(.system(.subheadline, design: .rounded, weight: .semibold)).foregroundStyle(Color.text).fixedSize()
                    .frame(width: 0, height: 0, alignment: isRight ? .trailing : .leading)
                    .position(x: spots[index].x + (isRight ? inset : -inset), y: spots[index].y + (isAbove ? -1 : 1) * line * 1.2)
            }
        }
    }

    private func y(_ place: Double) -> Double { (1 - place) * height }
}

/// The part of a graph without measurements.
public struct DottedLine: View {
    static let style = StrokeStyle(lineWidth: 2, lineCap: .round, dash: [0.1, 6])

    public init() {}

    public var body: some View {
        Path { $0.addLines([CGPoint(x: 2, y: 4), CGPoint(x: 26, y: 4)]) }
            .stroke(Color.lineStrong, style: DottedLine.style)
            .frame(width: 28, height: 8)
            .accessibilityHidden(true)
    }
}

nonisolated private struct Place: LayoutValueKey { static let defaultValue = 0.0 }

/// Puts each text under its place, but never past an end.
private struct AlongLayout: Layout {
    let inset: Double

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 0, height: subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for view in subviews {
            let size = view.sizeThatFits(.unspecified), middle = inset + view[Place.self] * (bounds.width - inset * 2)
            view.place(at: CGPoint(x: bounds.minX + max(0, min(middle - size.width / 2, bounds.width - size.width)), y: bounds.minY), proposal: .unspecified)
        }
    }
}
