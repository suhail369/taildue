import Foundation

/// Something a pet must not get, in the owner's words.
public struct Allergy: Identifiable, Equatable, Sendable {
    public enum Level: String, Codable, CaseIterable, Sendable { case mild, serious }

    public let id: UUID
    public let petID: UUID
    /// Such as "penicillin".
    public var what: String
    public var happened: String
    /// Nil when the owner is not sure.
    public var level: Level?
    public let added: Date

    public init(id: UUID, petID: UUID, what: String = "", happened: String = "", level: Level? = nil, added: Date) {
        (self.id, self.petID, self.what, self.happened, self.level, self.added) = (id, petID, what, happened, level, added)
    }
}

/// A few words about a pet with the day on which they were written.
public struct PetNote: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let petID: UUID
    public let day: Day
    public var text: String
    /// Two notes of one day stay in the order in which they were written.
    public let recorded: Date

    public init(id: UUID, petID: UUID, day: Day, text: String = "", recorded: Date) {
        (self.id, self.petID, self.day, self.text, self.recorded) = (id, petID, day, text, recorded)
    }
}

extension Records {
    /// Serious ones first, then in the order in which they were added.
    public func allergies(of pet: UUID) -> [Allergy] {
        allergies.values.filter { $0.petID == pet }
            .sorted { ($0.level == .serious ? 0 : 1, $0.added, $0.id.uuidString) < ($1.level == .serious ? 0 : 1, $1.added, $1.id.uuidString) }
    }

    /// Newest first.
    public func notes(of pet: UUID) -> [PetNote] {
        notes.values.filter { $0.petID == pet }.sorted { ($0.day, $0.recorded, $0.id.uuidString) > ($1.day, $1.recorded, $1.id.uuidString) }
    }
}
