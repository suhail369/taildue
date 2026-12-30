import DesignSystem
import Domain
import Foundation
import ImageIO
import Observation
import SwiftUI
import UniformTypeIdentifiers

/// A photo that was chosen for a pet and not cut yet.
struct OpenPicture: Identifiable {
    let id: UUID
    let file: Data
    let image: CGImage
    let crop: PhotoCrop
}

/// A page of the booklet from which a sticker is being cut.
struct OpenPage: Identifiable {
    /// The wish to cut a sticker that it belongs to.
    let id: UUID
    let page: UUID
    let file: Data
    let image: CGImage
    let cut: StickerCut
}

/// The pets' pictures, ready to draw. They stay in memory, so no screen ever waits for a file.
/// Booklet photos are larger and there are more of them, so only small ones stay, and only once they were seen.
@Observable final class PhotoAlbum {
    private struct Look: Hashable { let kind: Pet.Kind, tint: PetTint, photo: UUID? }

    private var photos: [UUID: Image] = [:]
    private var pages: [UUID: Image] = [:]
    @ObservationIgnored private var files: [Look: Data] = [:]
    @ObservationIgnored private let store: any PhotoStore

    init(store: any PhotoStore) { self.store = store }

    /// The photo, or the animal until there is one.
    func picture(kind: Pet.Kind?, photo: UUID?) -> PetPicture {
        photo.flatMap { photos[$0] }.map(PetPicture.photo) ?? (kind ?? .other).picture
    }

    func picture(of pet: Pet) -> PetPicture { picture(kind: pet.kind, photo: pet.photo) }

    func open(_ records: Records) async {
        await store.removeAll(except: records.photos)
        for id in records.pets.values.compactMap(\.photo) where photos[id] == nil { await load(id) }
    }

    /// To be moved and zoomed. Nil when the file is not a picture. The request is the choice it belongs to.
    func open(_ picture: Data, for request: UUID) async -> OpenPicture? {
        guard let size = PhotoAlbum.size(of: picture), let image = await PhotoAlbum.decode(picture, longestSide: 3000) else { return nil }
        return OpenPicture(id: request, file: picture, image: image, crop: PhotoCrop(width: size.width, height: size.height))
    }

    /// The photo a pet has already. What was cut off before is gone, so it can only be zoomed in further.
    func open(_ photo: UUID, for request: UUID) async -> OpenPicture? {
        guard let picture = await store.picture(photo) else { return nil }
        return await open(picture, for: request)
    }

    /// False when the phone is full.
    func keep(_ picture: OpenPicture, _ crop: PhotoCrop, as id: UUID) async -> Bool {
        guard (try? await store.keep(picture.file, as: id, for: .pet(crop))) != nil else { return false }
        await load(id)
        return photos[id] != nil
    }

    func remove(_ id: UUID) async {
        (photos[id], pages[id]) = (nil, nil)
        await store.remove(id)
    }

    // MARK: Booklet

    func keepPage(_ picture: Data, as id: UUID) async -> Bool { (try? await store.keep(picture, as: id, for: .booklet)) != nil }

    /// A small one for lists. Empty until `loadSmallPage` is done, or when the file is missing.
    func smallPage(_ id: UUID) -> Image? { pages[id] }

    func loadSmallPage(_ id: UUID) async {
        guard pages[id] == nil, let data = await store.picture(id), let image = await PhotoAlbum.decode(data, longestSide: 600) else { return }
        pages[id] = Image(decorative: image, scale: 1)
    }

    /// Everything that is in the file. Before 2026-12-28 pages were kept at 2400, and an old backup can still bring one.
    /// It takes a lot of memory, so the screen that shows it lets go of it afterwards.
    func page(_ id: UUID) async -> CGImage? {
        guard let data = await store.picture(id) else { return nil }
        return await PhotoAlbum.decode(data, longestSide: 2400)
    }

    /// Nil when the file is missing.
    func openPage(_ id: UUID, for request: UUID) async -> OpenPage? {
        guard let file = await store.picture(id), let size = PhotoAlbum.size(of: file), let image = await PhotoAlbum.decode(file, longestSide: 2400) else { return nil }
        return OpenPage(id: request, page: id, file: file, image: image, cut: StickerCut(width: size.width, height: size.height))
    }

    func keepSticker(from page: OpenPage, _ cut: StickerCut, as id: UUID) async -> Bool { (try? await store.keep(page.file, as: id, for: .sticker(cut))) != nil }

    // MARK: Vaccination card

    /// For a PDF: large enough to zoom in on a batch number, small enough to send ten of them.
    func paper(_ id: UUID, longestSide: Int = 1600) async -> CGImage? {
        guard let data = await store.picture(id) else { return nil }
        // Packing it a second time would make it larger and less clear.
        if let kept = PhotoAlbum.asKept(data), max(kept.width, kept.height) <= longestSide { return kept }
        guard let image = await PhotoAlbum.decode(data, longestSide: longestSide) else { return nil }
        return await PhotoAlbum.packed(image)
    }

    private nonisolated static func asKept(_ data: Data) -> CGImage? {
        CGDataProvider(data: data as CFData).flatMap { CGImage(jpegDataProviderSource: $0, decode: nil, shouldInterpolate: true, intent: .defaultIntent) }
    }

    /// As a JPEG, because a PDF keeps one as it is and stores any other picture many times larger.
    @concurrent private nonisolated static func packed(_ image: CGImage) async -> CGImage? {
        let file = NSMutableData()
        guard let end = CGImageDestinationCreateWithData(file, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(end, image, [kCGImageDestinationLossyCompressionQuality: 0.7] as CFDictionary)
        guard CGImageDestinationFinalize(end) else { return nil }
        return asKept(file as Data)
    }

    // MARK: Reminders

    /// For the reminder. Drawn once for each look, because one pet can have dozens of reminders.
    func file(for pet: Pet) -> Data? {
        let photo = pet.photo.flatMap { photos[$0] == nil ? nil : $0 }
        let look = Look(kind: pet.kind, tint: pet.tint, photo: photo)
        if let file = files[look] { return file }
        let file = PetTile(picture(kind: pet.kind, photo: photo), color: pet.tint.color, side: 100).file
        files[look] = file
        return file
    }

    /// 540 is enough for the biggest badge on the sharpest screen.
    private func load(_ id: UUID) async {
        guard let data = await store.picture(id), let image = await PhotoAlbum.decode(data, longestSide: 540) else { return }
        photos[id] = Image(decorative: image, scale: 1)
    }

    /// As it is seen, not as it is stored: a phone often stores a photo lying on its side.
    private nonisolated static func size(of picture: Data) -> (width: Int, height: Int)? {
        guard let source = CGImageSourceCreateWithData(picture as CFData, nil), let facts = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = facts[kCGImagePropertyPixelWidth] as? Int, let height = facts[kCGImagePropertyPixelHeight] as? Int else { return nil }
        return (facts[kCGImagePropertyOrientation] as? Int ?? 1) > 4 ? (height, width) : (width, height)
    }

    @concurrent private nonisolated static func decode(_ data: Data, longestSide: Int) async -> CGImage? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: longestSide, kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        return CGImageSourceCreateWithData(data as CFData, nil).flatMap { CGImageSourceCreateThumbnailAtIndex($0, 0, options) }
    }
}
