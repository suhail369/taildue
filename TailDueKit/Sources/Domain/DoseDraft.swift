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

    /// `nextInPast` can be right, when a dose was missed. It is stored once the owner says so.
    public enum Missing: Equatable, Sendable { case when, date, dateInFuture, nextDate, nextTooEarly, nextInPast }

    /// Who gave it. Until the owner says so, the usual vet counts, and only for a dose of today.
    public enum Giver: Equatable, Codable, Sendable { case nobodyNoted, vet(UUID) }

    public var when: When?
    public var next: Next?
    public var giver: Giver?
    /// Its fields are open while there is one, even an empty one. Optional also because older drafts on a phone do not have it.
    public var smallPrint: SmallPrint?

    public init(when: When? = nil, next: Next? = nil) {
        self.when = when
        self.next = next
    }

    public func vet(of pet: Pet, today: Day) -> UUID? {
        guard let given else { return nil }
        switch giver {
        case .nobodyNoted: return nil
        case .vet(let id): return pet.vets.contains(id) ? id : nil
        case nil: return given == today ? pet.usualVet : nil
        }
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

    /// A newer dose is recorded already, so this is an old page and its next date is only history.
    public func isOlder(than newest: Day?) -> Bool {
        guard let given, let newest else { return false }
        return given < newest
    }

    /// The next dose always comes after the one before it. Empty when there is none before it.
    public func earliestNext(newest: Day?) -> Day? { (given ?? newest)?.adding(days: 1) }

    public func missingWhen(today: Day) -> Missing? {
        switch when {
        case nil: .when
        case .picked(nil): .date
        case .today(let day), .picked(let day?): day > today ? .dateInFuture : nil
        case .notYet: nil
        }
    }

    /// `newest` is the day of the newest dose already recorded of the same item.
    public func missingNext(today: Day, newest: Day?) -> Missing? {
        guard let nextDue else { return isNotYet || next == .picked(nil) ? .nextDate : nil }
        if let earliest = earliestNext(newest: newest), nextDue < earliest { return .nextTooEarly }
        return nextDue < today && !isOlder(than: newest) ? .nextInPast : nil
    }
}
