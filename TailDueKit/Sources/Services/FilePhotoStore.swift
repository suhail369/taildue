import Domain
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Every photo is one JPEG file, the same as in a backup.
public struct FilePhotoStore: PhotoStore {
    enum Problem: Error { case notAPicture }

    let folder: URL

    public init(folder: URL) { self.folder = folder.appending(path: "Photos") }

    /// Drawing the picture again leaves out everything that is not the picture, such as the place it was taken.
    public func keep(_ picture: Data, as id: UUID, for use: PhotoUse) async throws {
        let small = try FilePhotoStore.smaller(picture, longestSide: use == .pet ? 1000 : 2400)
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

    static func smaller(_ picture: Data, longestSide: Int) throws -> Data {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: longestSide] as CFDictionary
        let result = NSMutableData()
        guard let source = CGImageSourceCreateWithData(picture as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options),
              let file = CGImageDestinationCreateWithData(result, UTType.jpeg.identifier as CFString, 1, nil) else { throw Problem.notAPicture }
        CGImageDestinationAddImage(file, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(file) else { throw Problem.notAPicture }
        return result as Data
    }
}
