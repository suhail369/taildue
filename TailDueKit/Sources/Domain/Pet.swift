import Foundation

public struct Pet: Identifiable, Hashable, Codable, Sendable {
    public enum Kind: String, CaseIterable, Codable, Sendable { case dog, cat, other }
    public enum Tint: String, CaseIterable, Codable, Sendable { case sky, lilac, rose, sand, slate }

    public let id: UUID
    public var name: String
    public var kind: Kind
    public var tint: Tint
    /// Set when a pet has died or lives somewhere else. Its reminders stop and its records stay.
    public var archived: Day?
    public let added: Date

    public init(id: UUID, name: String, kind: Kind, tint: Tint, archived: Day? = nil, added: Date) {
        self.id = id
        self.name = name
        self.kind = kind
        self.tint = tint
        self.archived = archived
        self.added = added
    }
}
