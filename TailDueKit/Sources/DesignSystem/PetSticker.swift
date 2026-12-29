import SwiftUI

extension View {
    /// Lifts something off the page the way a sticker does: a small, hard shadow, and a slight turn.
    func stuck(_ turn: Double) -> some View {
        compositingGroup().shadow(color: .black.opacity(0.24), radius: 0.5, x: 1, y: 3).rotationEffect(.degrees(turn))
    }
}

/// A pet as a sticker: its drawn animal cut out, or its photo or emoji in a circle. The name is always written next to it.
public struct PetSticker: View {
    let picture: PetPicture
    let color: PetColor
    let turn: Double
    @ScaledMetric private var side: CGFloat
    let largest: CGFloat

    public init(_ picture: PetPicture, color: PetColor, side: CGFloat = 60, turn: Double = 0) {
        (self.picture, self.color, self.turn, self.largest) = (picture, color, turn, side * 1.6)
        _side = ScaledMetric(wrappedValue: side, relativeTo: .headline)
    }

    public var body: some View {
        let side = min(side, largest)
        Group {
            if case .drawing(let animal) = picture { animal.picture(.sticker).frame(width: side * 1.14) } else { RoundSticker(picture: picture, color: color, side: side) }
        }
        .stuck(turn)
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

/// A photo has no outline that could be cut along, so it is a round sticker.
struct RoundSticker: View {
    let picture: PetPicture
    let color: PetColor
    let side: CGFloat

    var body: some View {
        PictureInside(picture: picture, color: color, side: side - 8)
            .frame(width: side - 8, height: side - 8)
            .background(color.fill)
            .clipShape(.circle)
            .padding(4)
            .background(Color.paper, in: .circle)
    }
}

/// A pet in the park. The first one stands behind the card that it holds, and the others sit on the hill.
public struct ParkPet: View {
    public enum Place { case holding, sitting, waving }
    let picture: PetPicture
    let color: PetColor
    let place: Place
    let width: CGFloat

    /// The width is that of the drawing. A round sticker is narrower, because it has no ears.
    public init(_ picture: PetPicture, color: PetColor, place: Place, width: CGFloat) { (self.picture, self.color, self.place, self.width) = (picture, color, place, width) }

    public var body: some View {
        Group {
            if case .drawing(let animal) = picture {
                animal.picture(pose).frame(width: width)
            } else {
                RoundSticker(picture: picture, color: color, side: width * 0.76).stuck(place == .holding ? -5 : 5)
            }
        }
        .accessibilityHidden(true)
    }

    private var pose: Animal.Pose { switch place { case .holding: .face; case .sitting: .sit; case .waving: .wave } }
}

extension View {
    /// A white card on the park needs a shadow, because the hills have no edge to stand out from.
    public func onPark() -> some View { compositingGroup().shadow(color: .black.opacity(0.14), radius: 14, y: 6) }
}

/// The paws of a pet that holds a card, to lay over its upper edge. A photo has none.
public struct ParkPaws: View {
    let picture: PetPicture
    let width: CGFloat

    public init(_ picture: PetPicture, width: CGFloat) { (self.picture, self.width) = (picture, width) }

    public var body: some View {
        if case .drawing(let animal) = picture {
            animal.picture(.paws).frame(width: width).shadow(color: .black.opacity(0.18), radius: 1, y: 1).accessibilityHidden(true).allowsHitTesting(false)
        }
    }
}
