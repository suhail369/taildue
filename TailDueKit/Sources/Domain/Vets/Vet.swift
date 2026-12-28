import Foundation

/// A vet or a clinic, saved once and linked to any number of pets.
public struct Vet: Identifiable, Hashable, Codable, Sendable {
    public struct Phone: Hashable, Codable, Sendable {
        /// As the owner wrote it.
        public var number: String
        /// "mobile" or "work", in the words of the phone's contact list. Empty for a number that was typed.
        public var label: String
        public var isMobile: Bool

        public init(_ number: String, label: String = "", isMobile: Bool = false) { (self.number, self.label, self.isMobile) = (number, label, isMobile) }
    }

    public let id: UUID
    public var name: String
    public var clinic: String
    /// The first one is for Call.
    public var phones: [Phone]
    /// The first one is for Directions.
    public var addresses: [String]
    public var email: String
    public var note: String
    /// The day the details were copied from Contacts. Later changes there do not reach the app.
    public var copied: Day?

    public init(id: UUID, name: String = "", clinic: String = "", phones: [Phone] = [], addresses: [String] = [], email: String = "", note: String = "", copied: Day? = nil) {
        (self.id, self.name, self.clinic, self.phones, self.addresses) = (id, name, clinic, phones, addresses)
        (self.email, self.note, self.copied) = (email, note, copied)
    }

    /// One of the two is always there.
    public var title: String { name.isEmpty ? clinic : name }
    /// The clinic, when the title is somebody's name.
    public var place: String? { name.isEmpty || clinic.isEmpty ? nil : clinic }

    /// What Call dials. Something typed that is no number cannot be called.
    public var call: Phone? { phones.first { $0.dial != nil } }
    public var message: Phone? { phones.first { $0.isMobile && $0.dial != nil } ?? call }
}

extension Vet.Phone {
    /// The part a phone can dial. Two numbers in one field, or an extension, end it.
    public var dial: String? {
        var dial = ""
        for character in number {
            if let digit = character.wholeNumberValue, digit < 10 { dial += String(digit) }
            else if character == "+", dial.isEmpty { dial = "+" }
            else if "/,;".contains(character) || character.isLetter, dial.contains(where: \.isNumber) { break }
        }
        return dial.filter(\.isNumber).count < 3 ? nil : dial
    }

    /// One number can be written with and without its country code. Only then is the rest allowed to differ.
    public func isSame(as other: Vet.Phone) -> Bool {
        func digits(_ phone: Vet.Phone) -> String { String((phone.dial ?? "").filter(\.isNumber).drop { $0 == "0" }) }
        let both = [digits(self), digits(other)].sorted { $0.count < $1.count }, short = both[0], long = both[1]
        return !short.isEmpty && (short == long || short.count >= 8 && long.hasSuffix(short))
    }
}
