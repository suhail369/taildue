import Foundation

/// What the owner has filled in about one dose so far.
public struct DoseDraft: Equatable, Codable, Sendable {
    public enum When: Equatable, Codable, Sendable {
        /// Holds the day it was tapped on, so a draft finished tomorrow does not become tomorrow's dose.
        case today(Day)
        /// Empty until the owner moves the date wheel. An untouched wheel shows today, which is not an answer.
        case picked(Day?)
        case notYet(due: Day?)
    }

    public enum Next: Equatable, Codable, Sendable { case threeWeeks, oneMonth, oneYear, picked(Day?) }

    public enum Missing: Equatable, Sendable { case when, date, dateInFuture, nextDate, nextTooEarly }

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

    /// Plain arithmetic on what the owner chose. The date itself comes from the vet.
    public var nextDue: Day? {
        if case .notYet(let due) = when { return due }
        guard let given else { return nil }
        return switch next {
        case .threeWeeks: given.adding(days: 21)
        case .oneMonth: given.adding(months: 1)
        case .oneYear: given.adding(months: 12)
        case .picked(let day): day
        case nil: nil
        }
    }

    public func missingWhen(today: Day) -> Missing? {
        switch when {
        case nil: .when
        case .picked(nil): .date
        case .today(let day), .picked(let day?): day > today ? .dateInFuture : nil
        case .notYet: nil
        }
    }

    public func missingNext() -> Missing? {
        switch when {
        case .notYet(due: nil): return .nextDate
        case .notYet: return nil
        default: break
        }
        if case .picked(nil) = next { return .nextDate }
        if let given, let nextDue, nextDue <= given { return .nextTooEarly }
        return nil
    }
}
