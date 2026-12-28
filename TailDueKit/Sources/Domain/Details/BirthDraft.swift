import Foundation

/// The birthday while it is being filled in.
public struct BirthDraft: Equatable, Sendable {
    public enum Precision: CaseIterable, Sendable { case exact, about, unknown }

    public enum Event: Equatable, Sendable {
        case precision(Precision)
        case day(Day)
        case year(Int)
        /// Nil when the owner knows only the year.
        case month(Int?)
    }

    public private(set) var precision: Precision
    public private(set) var day: Day?
    public private(set) var year: Int?
    public private(set) var month: Int?

    public init(_ birth: Birth?) {
        switch birth {
        case .day(let day): (precision, self.day, year, month) = (.exact, day, day.year, day.month)
        case .month(let month, let year): (precision, self.year, self.month) = (.about, year, month)
        case .year(let year): (precision, self.year) = (.about, year)
        case nil: precision = .unknown
        }
    }

    public var birth: Birth? {
        switch precision {
        case .exact: day.map(Birth.day)
        case .about: year.map { year in month.map { .month($0, year: year) } ?? .year(year) }
        case .unknown: nil
        }
    }

    /// The owner said that a date is known and has not given it yet. Saved like this, an earlier birthday would be gone.
    public var isUnfinished: Bool { precision != .unknown && birth == nil }

    /// Where the calendar opens.
    public func start(today: Day) -> Day { day ?? year.map { Day($0, month ?? 1, 1) } ?? today }

    /// Newest first. Some parrots and tortoises outlive their owners.
    public static func years(today: Day) -> [Int] { (today.year - 100...today.year).reversed() }

    /// Only months that have begun.
    public func months(today: Day) -> [Int] { Array(1...(year == today.year ? today.month : 12)) }

    public mutating func handle(_ event: Event, today: Day) {
        switch event {
        // What was filled in stays, so changing one's mind twice loses nothing.
        case .precision(let new): precision = new
        case .day(let new):
            guard new <= today else { return }
            (day, year, month) = (new, new.year, new.month)
        case .year(let new):
            guard new <= today.year else { return }
            year = new
            if let month, !months(today: today).contains(month) { self.month = nil }
        case .month(let new):
            if let new, !months(today: today).contains(new) { return }
            month = new
        }
        // The two ways of saying it never disagree.
        if day?.year != year || day?.month != month { day = nil }
    }
}
