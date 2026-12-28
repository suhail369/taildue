import DesignSystem
import Domain
import SwiftUI

/// How a pet looks everywhere in the app: its photo, or its animal until there is one.
struct PetFace: View {
    let kind: Pet.Kind?
    let photo: UUID?
    let color: PetColor
    var size = PetBadge.Size.regular
    @Environment(AppModel.self) private var app

    var body: some View { PetBadge(app.photos.picture(kind: kind, photo: photo), color: color, size: size) }
}

extension PetFace {
    /// An archived pet is shown without its colour.
    init(_ pet: Pet, size: PetBadge.Size = .regular) {
        self.init(kind: pet.kind, photo: pet.photo, color: pet.archived == nil ? pet.tint.color : .ready(.panel), size: size)
    }
}
