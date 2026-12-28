import CoreGraphics
import Foundation
import ImageIO
@testable import Services
import Testing
import UniformTypeIdentifiers

struct PhotoTests {
    /// A made-up phone photo with the place it was taken.
    func phonePhoto() throws -> Data {
        let context = try #require(CGContext(data: nil, width: 3000, height: 2000, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(red: 0.8, green: 0.6, blue: 0.3, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 3000, height: 2000))
        let data = NSMutableData(), place = [kCGImagePropertyGPSLatitude: 19.07, kCGImagePropertyGPSLongitude: 72.87] as CFDictionary
        let file = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(file, try #require(context.makeImage()), [kCGImagePropertyGPSDictionary: place] as CFDictionary)
        try #require(CGImageDestinationFinalize(file))
        return data as Data
    }

    func details(of picture: Data) throws -> [CFString: Any] {
        let source = try #require(CGImageSourceCreateWithData(picture as CFData, nil))
        return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    @Test func keptPhotosAreSmallAndForgetThePlace() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())"), photos = FilePhotoStore(folder: folder)
        defer { try? FileManager.default.removeItem(at: folder) }
        let original = try phonePhoto(), loki = UUID(), old = UUID()
        #expect(try details(of: original)[kCGImagePropertyGPSDictionary] != nil)
        try await photos.keep(original, as: loki, for: .pet)
        try await photos.keep(original, as: old, for: .booklet)
        let kept = try details(of: #require(await photos.picture(loki)))
        #expect(kept[kCGImagePropertyGPSDictionary] == nil)
        #expect(kept[kCGImagePropertyPixelWidth] as? Int == 1000 && kept[kCGImagePropertyPixelHeight] as? Int == 667)
        let page = try details(of: #require(await photos.picture(old)))
        #expect(page[kCGImagePropertyPixelWidth] as? Int == 2400 && page[kCGImagePropertyGPSDictionary] == nil, "a batch number has to stay readable")
        await photos.removeAll(except: [loki])
        #expect(await photos.picture(loki) != nil)
        #expect(await photos.picture(old) == nil)
    }

    @Test func aFileThatIsNoPictureIsRefused() async {
        let photos = FilePhotoStore(folder: FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())"))
        await #expect(throws: FilePhotoStore.Problem.self) { try await photos.keep(Data("hello".utf8), as: UUID(), for: .booklet) }
    }
}
