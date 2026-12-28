import DesignSystem
import Domain
import Foundation
import ImageIO
import Observation
import SwiftUI

/// The pets' pictures, ready to draw. They stay in memory, so no screen ever waits for a file.
@Observable final class PhotoAlbum {
    private struct Look: Hashable { let kind: Pet.Kind, tint: PetTint, photo: UUID? }

    private var photos: [UUID: Image] = [:]
    @ObservationIgnored private var files: [Look: Data] = [:]
    @ObservationIgnored private let store: any PhotoStore

    init(store: any PhotoStore) { self.store = store }

    /// The photo, or the animal until there is one.
    func picture(kind: Pet.Kind?, photo: UUID?) -> PetPicture {
        photo.flatMap { photos[$0] }.map(PetPicture.photo) ?? (kind ?? .other).picture
    }

    func open(_ used: Set<UUID>) async {
        await store.removeAll(except: used)
        for id in used where photos[id] == nil { await load(id) }
    }

    /// False when the file was not a picture or the phone is full.
    func keep(_ picture: Data, as id: UUID) async -> Bool {
        guard (try? await store.keep(picture, as: id)) != nil else { return false }
        await load(id)
        return photos[id] != nil
    }

    func remove(_ id: UUID) async {
        photos[id] = nil
        await store.remove(id)
    }

    /// For the reminder. Drawn once for each look, because one pet can have dozens of reminders.
    func file(for pet: Pet) -> Data? {
        let photo = pet.photo.flatMap { photos[$0] == nil ? nil : $0 }
        let look = Look(kind: pet.kind, tint: pet.tint, photo: photo)
        if let file = files[look] { return file }
        let file = PetTile(picture(kind: pet.kind, photo: photo), color: pet.tint.color, side: 100).file
        files[look] = file
        return file
    }

    private func load(_ id: UUID) async {
        guard let data = await store.picture(id), let image = await PhotoAlbum.decode(data) else { return }
        photos[id] = Image(decorative: image, scale: 1)
    }

    /// Large enough for the biggest badge on the sharpest screen.
    @concurrent private nonisolated static func decode(_ data: Data) async -> CGImage? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 540, kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        return CGImageSourceCreateWithData(data as CFData, nil).flatMap { CGImageSourceCreateThumbnailAtIndex($0, 0, options) }
    }
}
