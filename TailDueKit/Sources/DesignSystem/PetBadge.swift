import ImageIO
import SwiftUI
import UniformTypeIdentifiers

public enum PetPicture {
    case photo(Image)
    case drawing(Animal)
    /// For an animal that is not drawn yet.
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
            // The ring keeps the pet's colour visible around its photo.
            if case .photo = picture { PictureInside(picture: picture, color: color, side: side - 6).clipShape(.circle) } else { PictureInside(picture: picture, color: color, side: side) }
        }
        .frame(width: side, height: side)
        .background(color.fill, in: .circle)
        .accessibilityHidden(true)
    }
}

/// What stands on the pet's colour, in every shape a pet is shown in.
struct PictureInside: View {
    let picture: PetPicture
    let color: PetColor
    let side: CGFloat

    var body: some View {
        switch picture {
        case .photo(let photo): photo.resizable().scaledToFill().frame(width: side, height: side)
        case .drawing(let animal): animal.picture(.face).frame(width: side * 0.9).offset(y: -side * 0.02)
        case .emoji(let animal): Text(verbatim: animal).font(.system(size: side * 0.58))
        case .paw: Image(systemName: "pawprint.fill").font(.system(size: side * 0.46)).foregroundStyle(color.text)
        }
    }
}

/// The same picture as a square with round corners, the way iOS shows it beside a reminder.
public struct PetTile: View {
    let picture: PetPicture
    let color: PetColor
    let side: CGFloat

    public init(_ picture: PetPicture, color: PetColor, side: CGFloat) { (self.picture, self.color, self.side) = (picture, color, side) }

    public var body: some View {
        PictureInside(picture: picture, color: color, side: side)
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
