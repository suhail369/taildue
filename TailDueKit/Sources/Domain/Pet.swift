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

    public enum Sex: String, CaseIterable, Codable, Sendable { case female, male }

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
    /// In the owner's words. Empty when it was not filled in, the same as `chip`.
    public var breed: String
    public var sex: Sex?
    public var birth: Birth?
    /// The number of the microchip, as it was typed.
    public var chip: String

    public init(id: UUID, name: String, kind: Kind, tint: PetTint, photo: UUID? = nil, archived: Day? = nil, added: Date, vets: Set<UUID> = [], usualVet: UUID? = nil,
                breed: String = "", sex: Sex? = nil, birth: Birth? = nil, chip: String = "") {
        self.id = id
        self.name = name
        self.kind = kind
        self.tint = tint
        self.photo = photo
        self.archived = archived
        self.added = added
        self.vets = vets
        self.usualVet = usualVet
        (self.breed, self.sex, self.birth, self.chip) = (breed, sex, birth, chip)
    }
}
