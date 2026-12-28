import Domain
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Every photo is one JPEG file, the same as in a backup.
public struct FilePhotoStore: PhotoStore {
    enum Problem: Error { case notAPicture }

    let folder: URL

    public init(folder: URL) { self.folder = folder.appending(path: "Photos") }

    /// As small as a photo can be and still do its work. Measured on 2026-12-28 with made-up booklets that Apple's text reader had to read:
    /// one step smaller, or one step more compressed, and print of 5 points gets lost in a blurred, dark photo. Batch numbers are about that small.
    static let pageSide = 1600
    /// The app shows a pet at 360 pixels at most. The rest is for a larger picture later, because the original is not kept.
    static let petSide = 600
    private static let quality = 0.5

    /// Drawing the picture again leaves out everything that is not the picture, such as the place it was taken.
    public func keep(_ picture: Data, as id: UUID, for use: PhotoUse) async throws {
        let small = switch use {
        case .pet(let crop): try FilePhotoStore.packed(FilePhotoStore.cut(picture, crop))
        case .booklet: try FilePhotoStore.packed(FilePhotoStore.upright(picture, longestSide: FilePhotoStore.pageSide))
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try small.write(to: file(id), options: .atomic)
    }

    public func picture(_ id: UUID) async -> Data? { data(id) }

    public func remove(_ id: UUID) async { try? FileManager.default.removeItem(at: file(id)) }

    public func removeAll(except used: Set<UUID>) async {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files {
            guard let id = FilePhotoStore.id(file.lastPathComponent), !used.contains(id) else { continue }
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func file(_ id: UUID) -> URL { folder.appending(path: FilePhotoStore.name(id)) }

    // MARK: For backups

    static func name(_ id: UUID) -> String { id.uuidString + ".jpg" }

    static func id(_ name: String) -> UUID? { name.hasSuffix(".jpg") ? UUID(uuidString: String(name.dropLast(4))) : nil }

    func has(_ id: UUID) -> Bool { FileManager.default.fileExists(atPath: file(id).path) }

    func data(_ id: UUID) -> Data? { try? Data(contentsOf: file(id)) }

    /// A photo from a backup was made small before, so it stays exactly as it is.
    func bringBack(_ photo: Data, as id: UUID) throws {
        guard let source = CGImageSourceCreateWithData(photo as CFData, nil), CGImageSourceCreateImageAtIndex(source, 0, nil) != nil else { throw Problem.notAPicture }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try photo.write(to: file(id), options: .atomic)
    }

    // MARK: Making it small

    /// A phone often stores a photo lying on its side, with a note which way is up.
    private static func upright(_ picture: Data, longestSide: Int) throws -> CGImage {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: longestSide] as CFDictionary
        guard let source = CGImageSourceCreateWithData(picture as CFData, nil), let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { throw Problem.notAPicture }
        return image
    }

    /// The whole photo is first made just so small that the chosen square comes out at the right size. That needs the least memory.
    private static func cut(_ picture: Data, _ crop: PhotoCrop) throws -> CGImage {
        let longest = max(crop.width, crop.height)
        let whole = try upright(picture, longestSide: Int(min(longest, longest * Double(petSide) / crop.side).rounded(.up)))
        let scale = Double(whole.width) / crop.width, side = min((crop.side * scale).rounded(.down), Double(min(whole.width, whole.height)))
        let place = CGRect(x: min((crop.x * scale).rounded(.down), Double(whole.width) - side), y: min((crop.y * scale).rounded(.down), Double(whole.height) - side), width: side, height: side)
        guard let part = whole.cropping(to: place) else { throw Problem.notAPicture }
        return part
    }

    private static func packed(_ image: CGImage) throws -> Data {
        let result = NSMutableData()
        guard let file = CGImageDestinationCreateWithData(result, UTType.jpeg.identifier as CFString, 1, nil) else { throw Problem.notAPicture }
        CGImageDestinationAddImage(file, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(file) else { throw Problem.notAPicture }
        return result as Data
    }
}
