import Foundation

/// The facts to show at a clinic or a kennel, the same on the screen and in the PDF.
public struct VaccineCard: Equatable, Sendable {
    /// What the owner can leave out or add. The number may be a vet's own mobile, so it is only there when the owner asks for it.
    public struct Extras: Hashable, Sendable {
        public var photos = true
        public var vetPhone = false

        public init() {}
    }

    /// One vaccine or treatment.
    public struct Line: Identifiable, Equatable, Sendable {
        /// Only days. "Overdue by 5 days" would be wrong the day after a PDF was sent.
        public enum Next: Equatable, Sendable { case notEntered, due(Day), wasDue(Day) }

        public let item: TrackedItem
        /// The newest one. Nil for something that is planned and was never given.
        public let dose: Dose?
        /// Nil for an archived pet, which has nothing coming up.
        public let next: Next?
        public var id: UUID { item.id }
        public var photo: UUID? { dose?.photo }
    }

    /// A photo is shown once, also when several doses stand on that page.
    public struct Photo: Identifiable, Equatable, Sendable {
        public let id: UUID
        public let lines: [Line]
    }

    public struct UsualVet: Equatable, Sendable {
        public let name: String
        public let place: String?
        public let phone: String?
    }

    public let pet: Pet
    public let made: Day
    public let allergies: [Allergy]
    public let lines: [Line]
    public let photos: [Photo]
    public let vet: UsualVet?

    /// Nil while there is nothing to show at a clinic.
    public init?(of pet: Pet, in records: Records, on today: Day, with extras: Extras = Extras()) {
        let isHere = pet.archived == nil
        lines = records.items(of: pet.id).compactMap { item in
            let dose = records.doses(of: item.id).first
            // Something never given to an archived pet will not be given any more.
            guard isHere || dose != nil else { return nil }
            let next = records.nextDue(of: item).map { $0 < today ? Line.Next.wasDue($0) : .due($0) } ?? .notEntered
            return Line(item: item, dose: dose, next: isHere ? next : nil)
        }
        .sorted { Line.order($0.item) < Line.order($1.item) }
        guard !lines.isEmpty else { return nil }
        (self.pet, made, allergies) = (pet, today, records.allergies(of: pet.id))
        vet = records.usualVet(of: pet).map { UsualVet(name: $0.title, place: $0.place, phone: extras.vetPhone ? $0.call?.number : nil) }
        var photos: [Photo] = []
        for line in lines where extras.photos {
            guard let id = line.photo else { continue }
            if let index = photos.firstIndex(where: { $0.id == id }) { photos[index] = Photo(id: id, lines: photos[index].lines + [line]) } else { photos.append(Photo(id: id, lines: [line])) }
        }
        self.photos = photos
    }
}

private extension VaccineCard.Line {
    /// Vaccines come first, because a clinic or a kennel asks for those.
    static func order(_ item: TrackedItem) -> (Int, String, String) {
        let kind = switch item.kind { case .vaccine: 0; case .deworming: 1; case .tickAndFlea: 2 }
        return (kind, item.name.lowercased(), item.id.uuidString)
    }
}
