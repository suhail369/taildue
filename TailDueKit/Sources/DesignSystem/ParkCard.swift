import SwiftUI

/// A pet in the list of all pets. Its own colour is the sky, and it sits on the hill beside its words.
public struct ParkCard<Words: View, Need: View>: View {
    let picture: PetPicture
    let color: PetColor
    let words: Words
    let need: Need
    @Environment(\.dynamicTypeSize) private var textSize

    /// `need` stands on the hill, so it brings its own background.
    public init(picture: PetPicture, color: PetColor, @ViewBuilder words: () -> Words, @ViewBuilder need: () -> Need) {
        (self.picture, self.color, self.words, self.need) = (picture, color, words(), need())
    }

    private let width: CGFloat = 112

    public var body: some View {
        // Very large words would run over the hills, where they may be hard to read.
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.s3) {
                PetSticker(picture, color: color)
                words
                need
            }
            .card(color)
        } else {
            let shape = RoundedRectangle(cornerRadius: Radius.xl)
            VStack(alignment: .leading, spacing: 0) {
                words
                Spacer(minLength: 58)
                need
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(color.text)
            .padding(Space.s4)
            .padding(.trailing, width)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(alignment: .bottomTrailing) { pet }
            .background { ParkScene(sky: .of(color), hills: .card) }
            .clipShape(shape)
            .overlay { if color.isOwn { shape.strokeBorder(Color.line) } }
            .contentShape(shape)
        }
    }

    /// The feet of a drawing go on below the edge. A round sticker stays whole.
    private var pet: some View {
        let isDrawn = if case .drawing = picture { true } else { false }
        return ParkPet(picture, color: color, place: .sitting, width: width).padding(.trailing, isDrawn ? Space.s2 : Space.s5).offset(y: isDrawn ? 6 : -Space.s5)
    }
}
