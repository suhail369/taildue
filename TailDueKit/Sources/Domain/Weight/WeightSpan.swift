import Foundation

/// How far back the graph and the list go.
public enum WeightSpan: String, CaseIterable, Sendable {
    case threeMonths, year, all

    /// Nil when it starts with the first weight.
    public func start(_ today: Day) -> Day? {
        switch self {
        case .threeMonths: today.adding(months: -3)
        case .year: today.adding(months: -12)
        case .all: nil
        }
    }

    public func weights(in all: [Weight], today: Day) -> [Weight] {
        guard let start = start(today) else { return all }
        return all.filter { $0.day >= start }
    }

    /// The shortest one with two weights in it, so the graph never opens empty.
    /// `showing` is a weight that has to be in it, such as the one that was just saved.
    public static func shortest(for all: [Weight], today: Day, showing id: UUID? = nil) -> WeightSpan {
        allCases.first { span in
            let shown = span.weights(in: all, today: today)
            return shown.count > 1 && (id == nil || shown.contains { $0.id == id })
        } ?? .all
    }
}
