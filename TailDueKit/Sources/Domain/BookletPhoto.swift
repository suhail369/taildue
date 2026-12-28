import Foundation

/// A photo of a booklet page or a sticker. It is in the booklet from the moment it is chosen, and a dose only points at it,
/// so nothing is lost when a dose is undone or the owner stops halfway.
public struct BookletPhoto: Identifiable, Hashable, Codable, Sendable {
    /// Also the name of its file in the photo store.
    public let id: UUID
    public let petID: UUID
    public let added: Date
    /// The owner says that nothing more has to be typed in from it.
    public var isDone: Bool

    public init(id: UUID, petID: UUID, added: Date, isDone: Bool = false) {
        (self.id, self.petID, self.added, self.isDone) = (id, petID, added, isDone)
    }

    public enum Note: Equatable, Sendable {
        case noDates, doses(Int), done
        /// It shows the city licence and no vaccine, so there is nothing to type in from it.
        case licence
    }
}

/// A pet's photos of which nothing was typed in yet. The app cannot remind of what only stands on a photo.
public struct UndatedPhotos: Identifiable, Equatable, Sendable {
    public let pet: Pet
    public let photos: [BookletPhoto]
    public var id: UUID { pet.id }
}
