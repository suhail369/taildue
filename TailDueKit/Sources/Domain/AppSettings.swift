import Foundation

/// What the owner chose in Settings.
public struct AppSettings: Equatable, Codable, Sendable {
    public var reminders = ReminderSettings()
    public var trip = TripLimit.twoWeeks
    /// Nil follows the phone.
    public var unit: WeightUnit?
    /// Nil follows the phone.
    public var appearance: Appearance?

    public init() {}

    /// A choice that is missing or unknown, for example from another version, is as it was at first. The others stay.
    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        reminders = (try? saved.decode(ReminderSettings.self, forKey: .reminders)) ?? .init()
        trip = (try? saved.decode(TripLimit.self, forKey: .trip)) ?? .twoWeeks
        unit = try? saved.decode(WeightUnit.self, forKey: .unit)
        appearance = try? saved.decode(Appearance.self, forKey: .appearance)
    }
}

public enum Appearance: String, CaseIterable, Codable, Sendable { case light, dark }

/// How far apart due dates can be for the app to say that one trip could cover several pets.
public enum TripLimit: Int, CaseIterable, Codable, Sendable {
    case off = 0, week = 7, twoWeeks = 14, month = 30

    public var days: Int? { self == .off ? nil : rawValue }
}

public struct ReminderSettings: Equatable, Codable, Sendable {
    public static let leads = [7, 14, 21, 30]

    /// Time to book a visit.
    public private(set) var leadDays = 14
    /// The day after `leadDays` was last changed.
    ///
    /// The first reminder for something due soon may lie in the past by the new choice, and may not have come yet by the old one.
    /// It then comes on this day. Without it, asking for more notice could give less.
    public private(set) var leadSince: Day?
    public private(set) var hour = 9

    public init() {}

    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        if let days = try? saved.decode(Int.self, forKey: .leadDays), Self.leads.contains(days) { leadDays = days }
        leadSince = try? saved.decode(Day.self, forKey: .leadSince)
        if let hour = try? saved.decode(Int.self, forKey: .hour) { choose(hour: hour) }
    }

    public mutating func choose(lead days: Int, today: Day) {
        guard days != leadDays, Self.leads.contains(days) else { return }
        (leadDays, leadSince) = (days, today.adding(days: 1))
    }

    public mutating func choose(hour: Int) { if (0...23).contains(hour) { self.hour = hour } }

    /// The day on which it is time to book.
    func first(for due: Day) -> Day {
        let usual = due.adding(days: -leadDays)
        guard let leadSince, usual < leadSince, leadSince < due else { return usual }
        return leadSince
    }

    /// How long before the due date the first reminder comes, for a screen that promises it. Nil when only the day before and the day itself are left.
    public func daysAhead(for due: Day, today: Day) -> Int? {
        let first = first(for: due), days = first.days(until: due)
        return first > today && days > 1 ? days : nil
    }
}
