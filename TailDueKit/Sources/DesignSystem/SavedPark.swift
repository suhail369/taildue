import SwiftUI

/// What comes after recording: the pets above the sticker, and the rest on the page below.
/// The gold sky, the paper and the raised paw are only for something that worked out. Otherwise it is an ordinary day.
public struct SavedPark<Sticker: View, Content: View>: View {
    public struct Seen {
        let picture: PetPicture
        let color: PetColor
        public init(_ picture: PetPicture, color: PetColor) { (self.picture, self.color) = (picture, color) }
    }
    let isHappy: Bool
    let title: Text
    let detail: Text
    let pets: [Seen]
    let sticker: Sticker
    let content: Content
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 50.0

    /// With an empty sticker the pets sit on the edge of the page.
    public init(isHappy: Bool, title: Text, detail: Text, pets: [Seen], @ViewBuilder sticker: () -> Sticker, @ViewBuilder content: () -> Content) {
        (self.isHappy, self.title, self.detail, self.pets, self.sticker, self.content) = (isHappy, title, detail, pets, sticker(), content())
    }

    public var body: some View {
        // With very large text the words and the sticker need the room.
        let isLarge = textSize.isAccessibilitySize, hasSticker = Sticker.self != EmptyView.self
        VStack(spacing: -Radius.xl) {
            VStack(spacing: 0) {
                title.font(.system(size: min(titleSize, 80), weight: .heavy, design: .rounded)).accessibilityAddTraits(.isHeader)
                detail.font(.rowTitle)
                if !isLarge { seen.padding(.top, Space.s2) }
                sticker.padding(.top, isLarge ? Space.s4 : -Space.s5)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.text)
            .frame(maxWidth: 600)
            .padding(.horizontal, Space.s5)
            .padding(.bottom, Radius.xl + (hasSticker || isLarge ? Space.s3 : -Space.s1))
            .frame(maxWidth: .infinity)
            .background { if isHappy { Confetti() } }
            // Goes on above the page, behind the bar, and when the page is pulled down.
            .background(alignment: .bottom) { ParkScene(sky: isHappy ? .gold : .day, hills: isLarge || !hasSticker ? .low : .high, hasSun: false).frame(height: 1600) }
            content.page().padding(.top, Space.s2).background(Color.ground, in: .rect(topLeadingRadius: Radius.xl, topTrailingRadius: Radius.xl))
        }
    }

    private var seen: some View {
        let shown = Array(pets.prefix(3))
        return HStack(alignment: .bottom, spacing: -Space.s3) {
            ForEach(shown.indices, id: \.self) { ParkPet(shown[$0].picture, color: shown[$0].color, place: isHappy ? .waving : .sitting, width: shown.count == 1 ? 124 : 112) }
        }
    }
}
