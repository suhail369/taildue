import Foundation

/// One vaccine or treatment for one pet, such as rabies for Bruno. Its doses are the history.
///
/// A city licence is one too, because it also has a date to be reminded of. Each paper is a "dose", and no vet is involved.
public struct TrackedItem: Identifiable, Hashable, Codable, Sendable {
    public enum Kind: String, Codable, Sendable { case vaccine, deworming, tickAndFlea, licence }

    public let id: UUID
    public let petID: UUID
    public var kind: Kind
    /// As printed on the sticker. Empty for every other kind, which the screens name in the owner's language.
    public var name: String
    /// For an item that has no dose yet, such as a kitten whose vet said "come back on the 12th".
    public var firstDue: Day?

    public init(id: UUID, petID: UUID, kind: Kind, name: String, firstDue: Day? = nil) {
        self.id = id
        self.petID = petID
        self.kind = kind
        self.name = name
        self.firstDue = firstDue
    }

    public var treatment: Treatment { Treatment(kind, name) }

    /// Nothing about vets may be said or asked of it: no call, no visit, no "given".
    public var isLicence: Bool { kind == .licence }

    /// The same treatment written slightly differently is still one item, so "rabies " does not start a second history.
    public func isSame(kind: Kind, name: String) -> Bool { treatment.isSame(as: Treatment(kind, name)) }
}

/// What can be given, without saying to which pet.
public struct Treatment: Hashable, Codable, Sendable {
    public let kind: TrackedItem.Kind
    public let name: String

    public init(_ kind: TrackedItem.Kind, _ name: String = "") { (self.kind, self.name) = (kind, name) }

    /// Offered for every pet, because a different list for one of them would look like advice.
    public static let usual = [Treatment(.vaccine, "Rabies"), Treatment(.deworming), Treatment(.tickAndFlea)]

    public func isSame(as other: Treatment) -> Bool { kind == other.kind && name.trimmed.lowercased() == other.name.trimmed.lowercased() }
}

public struct Dose: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let itemID: UUID
    /// Of a licence: the day on which the owner typed it in. The paper's own first day is not asked for.
    public var given: Day
    /// As the vet wrote it, and of a licence the day it runs out. The app never works this out by itself.
    public var nextDue: Day?
    public let recorded: Date
    /// The booklet photo it can be checked against. Several doses can stand on one page.
    public var photo: UUID?
    /// The vet's name as it was then. It stays when the vet is renamed or removed.
    public var vet: String?
    /// Empty for most doses, and always for a licence.
    public var smallPrint: SmallPrint

    public init(id: UUID, itemID: UUID, given: Day, nextDue: Day?, recorded: Date, photo: UUID? = nil, vet: String? = nil, smallPrint: SmallPrint = SmallPrint()) {
        self.id = id
        self.itemID = itemID
        self.given = given
        self.nextDue = nextDue
        self.recorded = recorded
        self.photo = photo
        self.vet = vet
        self.smallPrint = smallPrint
    }
}
