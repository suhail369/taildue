import Foundation

/// Where everything on the graph stands. Places run from 0 to 1, from the left and from the bottom.
public struct WeightGraph: Equatable, Sendable {
    public struct Point: Equatable, Sendable {
        public let weight: Weight
        public let x: Double, y: Double
        /// More than 6 months without a weight lie before it.
        public let isAfterGap: Bool
    }

    /// A number at the side.
    public struct Mark: Equatable, Sendable { public let amount: Decimal, y: Double }

    /// A date below.
    public struct DayMark: Equatable, Sendable {
        public enum Look: Sendable { case day, month, year }
        public let day: Day, look: Look, x: Double
    }

    public let points: [Point]
    public let marks: [Mark]
    public let dayMarks: [DayMark]

    public var hasGap: Bool { points.contains(where: \.isAfterGap) }
    /// More dots than this would touch each other.
    public var isDense: Bool { points.count > 14 }

    /// `weights` are oldest first. One weight is a number and not a graph, so that gives nil.
    public init?(_ weights: [Weight], span: WeightSpan, today: Day, unit: WeightUnit) {
        guard weights.count > 1, let first = weights.first, let last = weights.last else { return nil }
        let start = span.start(today) ?? first.day, end = max(today, last.day), length = Double(start.days(until: end))
        func x(_ day: Day) -> Double { length == 0 ? 1 : Double(start.days(until: day)) / length }

        let values = weights.map { unit.thousandths($0.grams) }, scale = WeightGraph.scale(from: values.min()!, to: values.max()!), height = Double(scale.last! - scale[0])
        func y(_ value: Int) -> Double { Double(value - scale[0]) / height }

        points = weights.indices.map { index in
            Point(weight: weights[index], x: x(weights[index].day), y: y(values[index]), isAfterGap: index > 0 && weights[index - 1].day.days(until: weights[index].day) > 183)
        }
        marks = scale.map { Mark(amount: Decimal($0) / 1000, y: y($0)) }
        dayMarks = WeightGraph.days(from: start, to: end).map { DayMark(day: $0.day, look: $0.look, x: x($0.day)) }
    }

    /// The point whose column was tapped. A column reaches halfway to the next point, because the dot itself is too small to hit.
    public func point(at x: Double) -> Int {
        points.indices.dropLast().first { x < (points[$0].x + points[$0 + 1].x) / 2 } ?? points.count - 1
    }

    /// Two to five round numbers around the weights, in thousandths. They cover at least a fifth of the pet's weight,
    /// so 100 grams never look like a cliff. They do not start at zero, because a real change in a cat would look flat.
    static func scale(from low: Int, to high: Int) -> [Int] {
        // Ten times as large, so that halves and fifths stay whole numbers.
        let span = max((high - low) * 5, high), middle = (high + low) * 5, bottom = max(0, middle - span), top = middle + span
        let steps = [1, 2, 5, 10, 20, 50, 100, 200, 500].flatMap { [$0, $0 * 1000, $0 * 1_000_000] }.sorted()
        func ends(_ step: Int) -> ClosedRange<Int> { bottom / (step * 10)...(top + step * 10 - 1) / (step * 10) }
        let step = steps.first { ends($0).count <= 5 }!
        return ends(step).map { $0 * step }
    }

    /// First days of months, or of years when the graph is long. A short graph gets the days at its two ends.
    static func days(from start: Day, to end: Day) -> [(day: Day, look: DayMark.Look)] {
        let length = start.days(until: end), every = length <= 100 ? 1 : length <= 400 ? 3 : length <= 800 ? 6 : 12 * ((length + 1829) / 1830)
        var found: [(day: Day, look: DayMark.Look)] = [], day = Day(start.year, 1, 1)
        while day <= end {
            // In three months a year never needs saying.
            if day >= start { found.append((day, day.month == 1 && length > 100 ? .year : .month)) }
            day = day.adding(months: every)
        }
        if found.count > 1 { return found }
        return start == end ? [(end, .day)] : [(start, .day), (end, .day)]
    }
}
