import DesignSystem
import Domain
import SwiftUI

struct OpenCard: Hashable { let pet: UUID }

/// The way to a pet's card, from the list and from its page. Not there while the card would be empty.
struct CardChip: View {
    let pet: Pet
    @Environment(AppModel.self) private var app

    var body: some View {
        if VaccineCard(of: pet, in: app.records, on: app.today) != nil {
            NavigationLink(value: OpenCard(pet: pet.id)) { Text("Card") }
                .buttonStyle(.chip())
                .accessibilityLabel(Text("Vaccination card for \(pet.name)"))
        }
    }
}

/// A pet's proof, to show at a clinic, a kennel or a groomer.
struct CardView: View {
    let id: UUID
    @Environment(AppModel.self) private var app
    @State private var shared: CardModel?
    @State private var large: LargePicture?

    var body: some View {
        if let pet = app.records.pets[id], let card = VaccineCard(of: pet, in: app.records, on: app.today) {
            ScrollView { CardPaper(card: card, open: show).page() }
                .background(Color.ground)
                .inlineTitle()
                .bottomBar { Button("Share as PDF", systemImage: "square.and.arrow.up") { shared = CardModel(for: id, app: app) }.buttonStyle(.wide()) }
                .sheet(item: $shared) { CardShareSheet(model: $0).holdsTheScreen().environment(app).tint(.ink).foregroundStyle(Color.text) }
                .cover($large) { LargePictureView(picture: $0).holdsTheScreen().environment(app) }
        }
    }

    private func show(_ line: VaccineCard.Line) {
        guard let photo = line.photo else { return }
        large = LargePicture(title: Text(verbatim: line.item.title), detail: line.givenText) { [photos = app.photos] in await photos.page(photo) }
    }
}
