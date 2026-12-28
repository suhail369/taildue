import DesignSystem
import Domain
import SwiftUI

/// A booklet photo in a list. It is cut to fit, because opening it shows all of it.
struct SmallPage: View {
    let id: UUID
    @Environment(AppModel.self) private var app
    @State private var isMissing = false

    var body: some View {
        // The frame decides the size, never the photo.
        Color.panel
            .overlay {
                if let photo = app.photos.smallPage(id) {
                    photo.resizable().scaledToFill()
                } else if isMissing {
                    Image(systemName: "photo.badge.exclamationmark").foregroundStyle(Color.textQuiet)
                }
            }
            .clipShape(.rect(cornerRadius: Radius.sm))
            .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.line) }
            .contentShape(.rect)
            .task(id: id) {
                await app.photos.loadSmallPage(id)
                isMissing = app.photos.smallPage(id) == nil
            }
    }
}

extension BookletPhoto.Note {
    var text: Text {
        switch self {
        case .noDates: Text("No dates added yet")
        case .doses(1): Text("1 dose added")
        case .doses(let count): Text("\(count) doses added")
        case .done: Text("Done")
        }
    }

    var symbol: String? {
        switch self {
        case .noDates: nil
        case .doses: "checkmark"
        case .done: "checkmark.circle.fill"
        }
    }

    /// The word, with its sign where there is one.
    var label: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            if let symbol { Image(systemName: symbol).imageScale(.small).accessibilityHidden(true) }
            text
        }
    }
}

/// Opens one photo of a booklet, among all photos of that pet.
struct OpenPhoto: Hashable {
    let photo: UUID
    /// The dose it was opened from, if any.
    var dose: UUID?
}
