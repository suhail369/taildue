import CoreGraphics
import Domain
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
        try await photos.keep(original, as: loki, for: .pet(PhotoCrop(width: 3000, height: 2000)))
        try await photos.keep(original, as: old, for: .booklet)
        let kept = try details(of: #require(await photos.picture(loki)))
        #expect(kept[kCGImagePropertyGPSDictionary] == nil)
        #expect(kept[kCGImagePropertyPixelWidth] as? Int == 600 && kept[kCGImagePropertyPixelHeight] as? Int == 600)
        let page = try details(of: #require(await photos.picture(old)))
        #expect(page[kCGImagePropertyPixelWidth] as? Int == 1600 && page[kCGImagePropertyGPSDictionary] == nil, "a batch number has to stay readable")
        await photos.removeAll(except: [loki])
        #expect(await photos.picture(loki) != nil)
        #expect(await photos.picture(old) == nil)
    }

    /// Four colours in the corners, also as a phone stores it when held upright: on its side, with a note which way is up.
    /// The front camera can store it as in a mirror, so all eight ways are tried.
    @Test(arguments: 1...8) func theChosenPartIsKept(orientation: Int) async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())"), photos = FilePhotoStore(folder: folder)
        defer { try? FileManager.default.removeItem(at: folder) }
        // As it is seen: red and green above, blue and white below.
        let seen: [(right: Double, down: Double, colour: [Int])] = [(-9, -9, [1, 0, 0]), (9, -9, [0, 1, 0]), (-9, 9, [0, 0, 1]), (9, 9, [1, 1, 1])]
        let isTurned = orientation > 4, picture = try corners(orientation: orientation)
        for corner in seen {
            var crop = PhotoCrop(width: isTurned ? 2000 : 3000, height: isTurned ? 3000 : 2000)
            crop.zoom(to: 4)
            crop.move(right: corner.right, down: corner.down)
            let id = UUID()
            try await photos.keep(picture, as: id, for: .pet(crop))
            let kept = try #require(await photos.picture(id)), source = try #require(CGImageSourceCreateWithData(kept as CFData, nil)), image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
            #expect(image.width == image.height && image.width == 500, "never larger than what the photo has")
            #expect(try middle(of: image) == corner.colour, "turned \(orientation), corner \(corner.right), \(corner.down)")
        }
    }

    /// The page is there already, small and packed. Its sticker must come from the right place, in its own shape, and not get smaller again.
    @Test func aStickerIsCutFromAKeptPage() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())"), photos = FilePhotoStore(folder: folder), page = UUID()
        defer { try? FileManager.default.removeItem(at: folder) }
        try await photos.keep(corners(orientation: 1), as: page, for: .booklet)
        let kept = try #require(await photos.picture(page))
        for (right, down, colour) in [(-9.0, -9.0, [1, 0, 0]), (9, -9, [0, 1, 0]), (-9, 9, [0, 0, 1]), (9, 9, [1, 1, 1])] {
            var cut = StickerCut(width: 1600, height: 1067)
            cut.zoom(to: 4)
            cut.stretch(high: 0.7)
            cut.move(right: right, down: down)
            let id = UUID()
            try await photos.keep(kept, as: id, for: .sticker(cut))
            let file = try #require(await photos.picture(id)), source = try #require(CGImageSourceCreateWithData(file as CFData, nil)), image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
            #expect(abs(Double(image.width) - cut.wide) <= 1 && abs(Double(image.height) - cut.high) <= 1, "as many pixels as the page has there")
            #expect(try middle(of: image) == colour, "corner \(right), \(down)")
        }
        #expect(await photos.picture(page) == kept, "the page stays as it is")
    }

    /// Each colour as on or off.
    private func middle(of image: CGImage) throws -> [Int] {
        let dot = try #require(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        dot.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let bytes = try #require(dot.data).assumingMemoryBound(to: UInt8.self)
        return (0..<3).map { bytes[$0] > 127 ? 1 : 0 }
    }

    private func corners(orientation: Int) throws -> Data {
        // Where each colour has to stand in the file, so that it is seen in the right corner after turning. From the bottom left.
        let red = [1, 0, 0], green = [0, 1, 0], blue = [0, 0, 1], white = [1, 1, 1]
        let stored: [[Int]] = switch orientation {
        case 3: [green, red, white, blue]
        // 6: the first row is the right side, the first column the top. 8: the first row is the left side, the first column the bottom.
        case 6: [red, blue, green, white]
        case 8: [white, green, blue, red]
        // The same four as seen in a mirror.
        case 2: [white, blue, green, red]
        case 4: [red, green, blue, white]
        case 5: [green, white, red, blue]
        case 7: [blue, red, white, green]
        default: [blue, white, red, green]
        }
        let context = try #require(CGContext(data: nil, width: 3000, height: 2000, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        for (place, colour) in stored.enumerated() {
            context.setFillColor(red: Double(colour[0]), green: Double(colour[1]), blue: Double(colour[2]), alpha: 1)
            context.fill(CGRect(x: place % 2 * 1500, y: place / 2 * 1000, width: 1500, height: 1000))
        }
        let data = NSMutableData(), file = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(file, try #require(context.makeImage()), [kCGImagePropertyOrientation: orientation] as CFDictionary)
        try #require(CGImageDestinationFinalize(file))
        return data as Data
    }

    @Test func aFileThatIsNoPictureIsRefused() async {
        let photos = FilePhotoStore(folder: FileManager.default.temporaryDirectory.appending(path: "taildue-\(UUID())"))
        await #expect(throws: FilePhotoStore.Problem.self) { try await photos.keep(Data("hello".utf8), as: UUID(), for: .booklet) }
    }
}
