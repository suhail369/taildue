import DesignSystem
import Domain
import SwiftUI

struct WelcomeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 0) {
            // With very large text the words need all the room.
            if !textSize.isAccessibilitySize { WelcomePark().padding(.bottom, -Radius.xl).accessibilityHidden(true) }
            VStack(spacing: 0) {
                ViewThatFits(in: .vertical) {
                    words
                    ScrollView { words }
                }
                VStack(spacing: Space.s2) {
                    Button("Start with one pet") { app.addPet() }.buttonStyle(.wide())
                    Button("Restore a backup") { app.backup.page = .restore }.buttonStyle(.wide(.quiet))
                }
                // The words above can scroll, so the buttons are never the ones that are cut off.
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 600)
                .padding(Space.s5)
            }
            .frame(maxWidth: .infinity)
            .background(Color.ground, in: .rect(topLeadingRadius: Radius.xl, topTrailingRadius: Radius.xl))
        }
        .background(Color.ground)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Your pet’s booklet, on your phone").font(.screenTitle).accessibilityAddTraits(.isHeader)
            Text("Start with one pet and its newest vaccine. No account, and your records stay on your phone.").foregroundStyle(Color.textQuiet)
        }
        // The picture above gives way. Without this the headline is cut off instead, where it needs a second line.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 600, alignment: .leading)
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s6)
    }
}

/// What the app is about, in one picture: pets, and doses with a stamp. It is drawn for a phone of 402 by 540 points and gets smaller with the room that is left.
private struct WelcomePark: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        GeometryReader { space in
            let scale = min(space.size.width / 402, space.size.height / 540, 1.2)
            ZStack {
                ParkScene()
                HStack(spacing: -40) {
                    ParkPet(.drawing(.cat), color: .ready(.petRose), place: .sitting, width: 184)
                    ParkPet(.drawing(.dog), color: .ready(.petSky), place: .waving, width: 178)
                }
                .scaleEffect(scale, anchor: .bottom)
                .offset(x: 4, y: -Radius.xl)
                .frame(maxHeight: .infinity, alignment: .bottom)
                ZStack {
                    sticker("Rabies", "syringe.fill", .petRose, turn: -8).offset(x: -82)
                    sticker("Deworming", "pills.fill", .petSky, turn: 6).offset(x: 82, y: 84)
                }
                .scaleEffect(scale, anchor: .top)
                .padding(.top, 66 * scale)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(width: space.size.width, height: space.size.height)
        }
        .clipped()
        .ignoresSafeArea()
    }

    private func sticker(_ name: LocalizedStringKey, _ symbol: String, _ color: Color, turn: Double) -> some View {
        AlbumSticker(title: Text(name), symbol: symbol, color: .ready(color), day: Text(app.today.short), turn: turn, hasPhoto: false) {}.frame(width: 188)
    }
}
