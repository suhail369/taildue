import Foundation

/// One weighing of one pet.
public struct Weight: Identifiable, Equatable, Sendable {
    /// From a single gram up to the longest number that fits the field.
    public static let possible = 1...9_999_999

    public let id: UUID
    public let petID: UUID
    public var day: Day
    public var grams: Int
    /// When it was typed in. Two weights on one day stay in that order.
    public let recorded: Date

    public init(id: UUID, petID: UUID, day: Day, grams: Int, recorded: Date) {
        (self.id, self.petID, self.day, self.grams, self.recorded) = (id, petID, day, grams, recorded)
    }

    /// Whether to ask "Is 42 kg right?" before saving: more than 30% away from the weight before it.
    /// In its first year an animal grows fast, so then only when it more than doubled or lost more than 30%.
    public static func isSurprising(_ grams: Int, after before: Int, on day: Day, born: Birth? = nil) -> Bool {
        if let born, day < born.latest.adding(months: 12) { return grams > before * 2 || (before - grams) * 10 > before * 3 }
        return abs(grams - before) * 10 > before * 3
    }
}

extension Records {
    /// Oldest first.
    public func weights(of pet: UUID) -> [Weight] {
        weights.values.filter { $0.petID == pet }.sorted { ($0.day, $0.recorded, $0.id.uuidString) < ($1.day, $1.recorded, $1.id.uuidString) }
    }

    /// The one to compare a new weight with. An earlier one of the same day counts.
    public func weight(of pet: UUID, before day: Day, except id: UUID) -> Weight? {
        weights(of: pet).last { $0.day <= day && $0.id != id }
    }
}
