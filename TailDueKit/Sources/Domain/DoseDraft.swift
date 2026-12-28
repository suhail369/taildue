import Foundation

/// What the owner has filled in about one dose so far.
public struct DoseDraft: Equatable, Codable, Sendable {
    public enum When: Equatable, Codable, Sendable {
        /// Holds the day it was tapped on, so a draft finished tomorrow does not become tomorrow's dose.
        case today(Day)
        /// Empty until the owner taps a day in the calendar.
        case picked(Day?)
        case notYet(due: Day?)
    }

    public enum Next: Hashable, Codable, Sendable {
        case twoWeeks, threeWeeks, oneMonth, twoMonths, threeMonths, sixMonths, oneYear, threeYears
        case picked(Day?)

        /// The same for every item, because a shorter list for one of them would look like advice.
        public static let quick: [Next] = [.twoWeeks, .threeWeeks, .oneMonth, .twoMonths, .threeMonths, .sixMonths, .oneYear, .threeYears]

        /// Plain arithmetic on what the owner chose. The date itself comes from the vet.
        public func day(after given: Day) -> Day? {
            switch self {
            case .twoWeeks: given.adding(days: 14)
            case .threeWeeks: given.adding(days: 21)
            case .oneMonth: given.adding(months: 1)
            case .twoMonths: given.adding(months: 2)
            case .threeMonths: given.adding(months: 3)
            case .sixMonths: given.adding(months: 6)
            case .oneYear: given.adding(months: 12)
            case .threeYears: given.adding(months: 36)
            case .picked(let day): day
            }
        }
    }

    public enum Missing: Equatable, Sendable { case when, date, dateInFuture, nextDate, nextTooEarly, nextInPast }

    public var when: When?
    public var next: Next?

    public init(when: When? = nil, next: Next? = nil) {
        self.when = when
        self.next = next
    }

    public var given: Day? {
        switch when {
        case .today(let day): day
        case .picked(let day): day
        case .notYet, nil: nil
        }
    }

    public var isNotYet: Bool { if case .notYet = when { true } else { false } }

    public var nextDue: Day? {
        if case .notYet(let due) = when { return due }
        guard let given else { return nil }
        return next?.day(after: given)
    }

    /// The next dose is still to come, so its date is never before today, and always after the dose before it.
    public func earliestNext(today: Day) -> Day {
        given.map { max($0.adding(days: 1), today) } ?? today
    }

    public func missingWhen(today: Day) -> Missing? {
        switch when {
        case nil: .when
        case .picked(nil): .date
        case .today(let day), .picked(let day?): day > today ? .dateInFuture : nil
        case .notYet: nil
        }
    }

    public func missingNext(today: Day) -> Missing? {
        if case .notYet(let due) = when {
            guard let due else { return .nextDate }
            return due < today ? .nextInPast : nil
        }
        if case .picked(nil) = next { return .nextDate }
        if let given, let nextDue, nextDue <= given { return .nextTooEarly }
        if let nextDue, nextDue < today { return .nextInPast }
        return nil
    }
}
