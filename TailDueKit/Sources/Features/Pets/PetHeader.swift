import DesignSystem
import Domain
import SwiftUI

/// The top of a pet's page: the pet in the park, below a sky in its own colour. An archived pet has no park.
struct PetHeader: View {
    /// How far the page comes up over the hill.
    nonisolated static let overlap: CGFloat = 32
    /// About the middle of the buttons at the top of the screen.
    nonisolated static let bars: CGFloat = 70
    let pet: Pet
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize

    private var isHere: Bool { pet.archived == nil }

    var body: some View {
        HStack(alignment: .bottom, spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: pet.name).font(.petName).accessibilityAddTraits(.isHeader)
                // An archived pet does not keep getting older.
                if isHere, let age = pet.birth?.age(on: app.today) { Text("\(Text(pet.kind.name)), \(age.words)") } else { Text(pet.kind.name) }
                if let birth = pet.birth { Text("Born \(birth.words)") }
            }
            .font(.detail.weight(.medium))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The hills begin below the last line, because they may have a different brightness than the sky.
            .padding(.bottom, isHere ? 76 : Space.s4)
            if !textSize.isAccessibilitySize || !isHere { picture }
        }
        .foregroundStyle(isHere ? pet.tint.color.text : .text)
        .padding(.top, Space.s2)
        .padding(.bottom, Self.overlap)
        .frame(maxWidth: 600)
        .padding(.horizontal, Space.s5)
        .frame(maxWidth: .infinity)
        .background(alignment: .bottom) { sky }
    }

    @ViewBuilder private var picture: some View {
        if isHere {
            ParkPet(app.photos.picture(of: pet), color: pet.tint.color, place: .sitting, width: 146).padding(.bottom, -6)
        } else {
            PetFace(pet, size: .large).padding(.bottom, Space.s4)
        }
    }

    /// Goes on above the page, behind the bar, and when the page is pulled down.
    @ViewBuilder private var sky: some View {
        Group { if isHere { ParkScene(sky: .of(pet.tint.color), hills: .low) } else { Color.petSlate } }.frame(height: 1200)
    }
}
