import Foundation

/// When a pet was born, as exactly as the owner knows it. For a rescued one that is often only a year.
public enum Birth: Hashable, Sendable {
    case day(Day), month(Int, year: Int), year(Int)

    /// How it is stored: "2022-06-14", "2022-06" or "2022".
    public var text: String {
        switch self {
        case .day(let day): day.iso
        case .month(let month, let year): String(Day(year, month, 1).iso.dropLast(3))
        case .year(let year): String(Day(year, 1, 1).iso.dropLast(6))
        }
    }

    public init?(text: String) {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false).count
        guard (1...3).contains(parts), let day = Day(iso: text + String(repeating: "-01", count: 3 - parts)) else { return nil }
        self = parts == 3 ? .day(day) : parts == 2 ? .month(day.month, year: day.year) : .year(day.year)
    }

    /// The last day on which it can have been. A pet counts as young for as long as it may still be.
    public var latest: Day {
        switch self {
        case .day(let day): day
        case .month(let month, let year): Day(year, month, Day.length(ofMonth: month, year: year))
        case .year(let year): Day(year, 12, 31)
        }
    }

    /// Nil when the pet was not born yet on that day.
    public func age(on today: Day) -> Age? {
        switch self {
        case .day(let day):
            guard day <= today else { return nil }
            var months = (today.year - day.year) * 12 + today.month - day.month
            if day.adding(months: months) > today { months -= 1 }
            if months >= 12 { return Age(months / 12, .year, months: months % 12) }
            if months >= 2 { return Age(months, .month) }
            let days = day.days(until: today)
            return days >= 7 ? Age(days / 7, .week) : Age(days, .day)
        case .month(let month, let year):
            let months = (today.year - year) * 12 + today.month - month
            return months < 0 ? nil : months >= 12 ? Age(months / 12, .year, months: months % 12, isAbout: true) : Age(months, .month, isAbout: true)
        case .year(let year):
            return today.year < year ? nil : Age(today.year - year, .year, isAbout: true)
        }
    }
}

/// How people say it: a kitten in weeks, a grown cat in years and months. Zero means less than one.
public struct Age: Equatable, Sendable {
    public enum Unit: String, Decodable, Sendable { case day, week, month, year }

    public let count: Int
    public let unit: Unit
    /// Beyond the full years. Zero when only the year of birth is known.
    public let months: Int
    /// Worked out from a month or a year.
    public let isAbout: Bool

    public init(_ count: Int, _ unit: Unit, months: Int = 0, isAbout: Bool = false) { (self.count, self.unit, self.months, self.isAbout) = (count, unit, months, isAbout) }
}

extension Birth: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer(), text = try container.decode(String.self)
        guard let birth = Birth(text: text) else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a birthday: \(text)") }
        self = birth
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}
