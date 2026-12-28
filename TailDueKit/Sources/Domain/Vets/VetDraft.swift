import Foundation

/// What the app takes from the one contact the owner picks. The picture, birthday and notes stay in Contacts.
public struct ContactCopy: Equatable, Sendable {
    public var name: String, clinic: String, phones: [Vet.Phone], addresses: [String], email: String

    public init(name: String, clinic: String, phones: [Vet.Phone], addresses: [String], email: String) {
        // A clinic saved as a contact has its name in both places.
        self.name = name.trimmed == clinic.trimmed ? "" : name.trimmed
        self.clinic = clinic.trimmed
        (self.phones, self.addresses, self.email) = (phones.filter { !$0.number.trimmed.isEmpty }, addresses.map(\.trimmed).filter { !$0.isEmpty }, email.trimmed)
    }
}

/// The form of a vet. It always has at least one field for a number and one for an address.
public struct VetDraft: Equatable, Sendable {
    public var name = "", clinic = "", email = "", note = ""
    public var phones: [Vet.Phone]
    public var addresses: [String]
    public private(set) var copied: Day?

    public init(_ vet: Vet? = nil) {
        phones = vet?.phones ?? []
        addresses = vet?.addresses ?? []
        if let vet { (name, clinic, email, note, copied) = (vet.name, vet.clinic, vet.email, vet.note, vet.copied) }
        fill()
    }

    /// The note is the owner's own, so it stays.
    mutating func take(_ contact: ContactCopy, on day: Day) {
        (name, clinic, email, phones, addresses, copied) = (contact.name, contact.clinic, contact.email, contact.phones, contact.addresses, day)
        fill()
    }

    private mutating func fill() {
        if phones.isEmpty { phones = [Vet.Phone("")] }
        if addresses.isEmpty { addresses = [""] }
    }

    public var hasName: Bool { !name.trimmed.isEmpty || !clinic.trimmed.isEmpty }
    public var hasNumber: Bool { phones.contains { !$0.number.trimmed.isEmpty } }

    /// The first one is the main one.
    public mutating func makeMain(phone index: Int) { phones.insert(phones.remove(at: index), at: 0) }
    public mutating func makeMain(address index: Int) { addresses.insert(addresses.remove(at: index), at: 0) }

    func vet(_ id: UUID) -> Vet {
        Vet(id: id, name: name.trimmed, clinic: clinic.trimmed,
            phones: phones.map { Vet.Phone($0.number.trimmed, label: $0.label, isMobile: $0.isMobile) }.filter { !$0.number.isEmpty },
            addresses: addresses.map(\.trimmed).filter { !$0.isEmpty }, email: email.trimmed, note: note.trimmed, copied: copied)
    }
}
