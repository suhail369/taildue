import DesignSystem
import Domain
import SwiftUI

/// The pets in the park above the list, the one whose turn is first at the front.
struct DueStage: View {
    let pets: [Pet]
    /// The first one stands behind the card below, instead of sitting on the hill.
    let holdsCard: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    static func height(_ textSize: DynamicTypeSize) -> CGFloat { textSize.isAccessibilitySize ? 62 : 100 }

    var body: some View {
        // With very large text there is only room for the one that matters.
        let shown = Array(pets.prefix(textSize.isAccessibilitySize ? 1 : 3))
        ZStack(alignment: .bottom) {
            ForEach(Array(shown.enumerated()).reversed(), id: \.element.id) { index, pet in
                if index == 0, holdsCard { HoldingPet(pet: pet) } else { sitting(pet, spot(index, of: shown.count)) }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.height(textSize), alignment: .bottom)
        // The next card comes up to the pets, and lies in front of them.
        .padding(.bottom, -Space.s3)
        .accessibilityHidden(true)
    }

    private func sitting(_ pet: Pet, _ spot: (x: CGFloat, width: CGFloat)) -> some View {
        SeenPet(pet: pet, place: .sitting, width: textSize.isAccessibilitySize ? 52 : spot.width).offset(x: spot.x, y: 12)
    }

    private func spot(_ index: Int, of count: Int) -> (x: CGFloat, width: CGFloat) {
        if holdsCard { count == 2 ? (112, 100) : index == 1 ? (74, 88) : (142, 78) } else {
            switch count {
            case 1: (0, 104)
            case 2: (index == 0 ? -58 : 58, 100)
            default: (index == 0 ? 0 : index == 1 ? -108 : 108, 94)
            }
        }
    }
}

/// Goes on above the page, behind the title, and down behind the first card.
struct DuePark: View {
    @Environment(\.dynamicTypeSize) private var textSize
    private let above: CGFloat = 700

    var body: some View { ParkScene().frame(height: above + DueStage.height(textSize) + 132).offset(y: -above) }
}

private struct SeenPet: View {
    let pet: Pet
    let place: ParkPet.Place
    let width: CGFloat
    @Environment(AppModel.self) private var app

    var body: some View { ParkPet(app.photos.picture(of: pet), color: pet.tint.color, place: place, width: width) }
}

/// Where a pet that holds a card stands, so that its paws fit its face.
private enum Hold {
    static let x: CGFloat = -62
    static func width(_ textSize: DynamicTypeSize) -> CGFloat { textSize.isAccessibilitySize ? 112 : 172 }
}

private struct HoldingPet: View {
    let pet: Pet
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let width = Hold.width(textSize)
        SeenPet(pet: pet, place: .holding, width: width).offset(x: Hold.x, y: width * 0.115)
    }
}

extension View {
    /// A card that lies on the park, with the paws of the pet over its edge.
    func held(by pet: Pet?) -> some View { modifier(HeldCard(pet: pet)) }
}

private struct HeldCard: ViewModifier {
    let pet: Pet?
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize

    func body(content: Content) -> some View {
        if let pet {
            let width = Hold.width(textSize)
            content
                .onPark()
                .overlay(alignment: .top) { ParkPaws(app.photos.picture(of: pet), width: width).offset(x: Hold.x, y: -width * 0.062) }
        } else { content }
    }
}
