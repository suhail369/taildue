import DesignSystem
import Domain
import SwiftUI

/// Picture, name, animal and colour. The same when adding a pet and when changing it later.
struct PetFields: View {
    @Binding var name: String
    @Binding var kind: Pet.Kind?
    @Binding var tint: PetTint
    let photo: PhotoDraft
    let send: (PhotoDraft.Event) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            PhotoField(draft: photo, kind: kind, color: tint.color, send: send)
            LabelledField("Name", text: $name)
            AnimalField(kind: $kind)
            ColorField(tint: $tint)
        }
    }
}
