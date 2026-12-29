import DesignSystem
import Domain
import SwiftUI

/// Picture, name, animal and colour. The same when adding a pet and when changing it later.
struct PetFields: View {
    @Binding var name: String
    @Binding var kind: Pet.Kind?
    @Binding var tint: PetTint
    let photo: PhotoDraft
    /// Off where the pet stands above the page already.
    var hasPicture = true
    var isNaming: FocusState<Bool>.Binding?
    let send: (PhotoDraft.Event) -> Void

    static let namePlace = "pet name"

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            if hasPicture { PhotoField(draft: photo, kind: kind, color: tint.color, send: send) }
            else { PhotoButtons(draft: photo, isOfPet: true, send: send).frame(maxWidth: .infinity) }
            LabelledField("Name", text: $name, isFocused: isNaming).id(Self.namePlace)
            AnimalField(kind: $kind)
            ColorField(tint: $tint)
        }
    }
}
