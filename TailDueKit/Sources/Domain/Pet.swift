import Foundation

public struct Pet: Identifiable, Hashable, Codable, Sendable {
    public enum Kind: String, CaseIterable, Codable, Sendable {
        case dog, cat
        case rabbit, hamster, bird, fish, turtle, mouse, lizard, snake
        case horse, cow, goat, sheep, pig, chicken, duck
        /// Any animal that is not in the list.
        case other

        /// What is behind "Other", most common first.
        public static let lessCommon = allCases.filter { $0 != .dog && $0 != .cat }
    }

    public let id: UUID
    public var name: String
    public var kind: Kind
    public var tint: PetTint
    /// The name of the photo in the photo store.
    public var photo: UUID?
    /// Set when a pet has died or lives somewhere else. Its reminders stop and its records stay.
    public var archived: Day?
    public let added: Date
    /// Every vet that sees this pet, the usual one included.
    public var vets: Set<UUID>
    /// The one that is called to book. A pet can have vets and no usual one.
    public var usualVet: UUID?

    public init(id: UUID, name: String, kind: Kind, tint: PetTint, photo: UUID? = nil, archived: Day? = nil, added: Date, vets: Set<UUID> = [], usualVet: UUID? = nil) {
        self.id = id
        self.name = name
        self.kind = kind
        self.tint = tint
        self.photo = photo
        self.archived = archived
        self.added = added
        self.vets = vets
        self.usualVet = usualVet
    }
}
