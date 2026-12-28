import ImageIO
import SwiftUI
import UniformTypeIdentifiers

public enum PetPicture {
    case photo(Image)
    case emoji(String)
    /// For any other animal. The paw emoji is dark grey and disappears on a dark colour, so this one is drawn in the text colour.
    case paw
}

/// The pet's photo, or its animal until there is one, on the pet's colour. The name is always written next to it.
public struct PetBadge: View {
    public enum Size { case small, regular, large }
    let picture: PetPicture
    let color: PetColor
    @ScaledMetric private var side: CGFloat

    public init(_ picture: PetPicture, color: PetColor, size: Size = .regular) {
        (self.picture, self.color) = (picture, color)
        _side = switch size {
        case .small: ScaledMetric(wrappedValue: 40, relativeTo: .headline)
        case .regular: ScaledMetric(wrappedValue: 52, relativeTo: .title2)
        case .large: ScaledMetric(wrappedValue: 92, relativeTo: .largeTitle)
        }
    }

    public var body: some View {
        let side = min(side, 120)
        Group {
            switch picture {
            case .emoji(let animal): Text(verbatim: animal).font(.system(size: side * 0.56))
            case .paw: Image(systemName: "pawprint.fill").font(.system(size: side * 0.45)).foregroundStyle(color.text)
            // The ring keeps the pet's colour visible around its photo.
            case .photo(let photo): photo.resizable().scaledToFill().frame(width: side - 6, height: side - 6).clipShape(.circle)
            }
        }
        .frame(width: side, height: side)
        .background(color.fill, in: .circle)
        .accessibilityHidden(true)
    }
}

/// The same picture as a square with round corners, the way iOS shows it beside a reminder.
public struct PetTile: View {
    let picture: PetPicture
    let color: PetColor
    let side: CGFloat

    public init(_ picture: PetPicture, color: PetColor, side: CGFloat) { (self.picture, self.color, self.side) = (picture, color, side) }

    public var body: some View {
        Group {
            switch picture {
            case .emoji(let animal): Text(verbatim: animal).font(.system(size: side * 0.62))
            case .paw: Image(systemName: "pawprint.fill").font(.system(size: side * 0.5)).foregroundStyle(color.text)
            case .photo(let photo): photo.resizable().scaledToFill()
            }
        }
        .frame(width: side, height: side)
        .background(color.fill)
        .clipped()
        .accessibilityHidden(true)
    }

    /// As an image file, for the reminder itself.
    public var file: Data? {
        let renderer = ImageRenderer(content: self)
        renderer.scale = 3
        guard let image = renderer.cgImage else { return nil }
        let data = NSMutableData()
        guard let file = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(file, image, nil)
        return CGImageDestinationFinalize(file) ? data as Data : nil
    }
}
