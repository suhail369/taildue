import DesignSystem
import Domain
import SwiftUI

/// How a pet looks beside its name: a sticker with its photo, or its animal until there is one.
struct PetFace: View {
    let kind: Pet.Kind?
    let photo: UUID?
    let color: PetColor
    var size = PetBadge.Size.regular
    /// An archived pet is no sticker, and has no colour.
    var isQuiet = false
    @Environment(AppModel.self) private var app

    var body: some View {
        let picture = app.photos.picture(kind: kind, photo: photo)
        if isQuiet { PetBadge(picture, color: .ready(.panel), size: size) } else { PetSticker(picture, color: color, side: size == .large ? 96 : 52) }
    }
}

extension PetFace {
    init(_ pet: Pet, size: PetBadge.Size = .regular) {
        self.init(kind: pet.kind, photo: pet.photo, color: pet.tint.color, size: size, isQuiet: pet.archived != nil)
    }
}
