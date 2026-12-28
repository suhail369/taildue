import DesignSystem
import Domain
import Foundation
import Observation
import SwiftUI

/// Carries out what `CardShare` decides.
@Observable final class CardModel: Identifiable {
    let id = UUID()
    private(set) var share = CardShare()
    let app: AppModel
    /// The card with everything on it. A switch is only there for something this pet has.
    let whole: VaccineCard?
    @ObservationIgnored private let pet: UUID
    /// The photos made ready for paper, so a switch does not do that again.
    @ObservationIgnored private var photos: [UUID: CGImage] = [:]
    @ObservationIgnored private var face: PetPicture?

    init(for pet: UUID, app: AppModel) {
        (self.pet, self.app) = (pet, app)
        var all = VaccineCard.Extras()
        (all.vetPhone, all.licence) = (true, true)
        whole = app.records.pets[pet].flatMap { VaccineCard(of: $0, in: app.records, on: app.today, with: all) }
    }

    func send(_ event: CardShare.Event) {
        switch share.handle(event, newID: app.clock.newID) {
        case .draw(let extras, let request): Task { send(await draw(extras).map { .drawn($0, request: request) } ?? .notDrawn(request: request)) }
        case .write(let pdf, let request):
            Task {
                let file = try? await app.files.write(pdf, named: (whole?.fileName ?? "") + ".pdf")
                send(file.map { .written($0, request: request) } ?? .notWritten(request: request))
            }
        case nil: break
        }
    }

    private func draw(_ extras: VaccineCard.Extras) async -> Data? {
        guard let pet = app.records.pets[pet], let card = VaccineCard(of: pet, in: app.records, on: app.today, with: extras) else { return nil }
        for photo in card.photos where photos[photo.id] == nil { photos[photo.id] = await app.photos.paper(photo.id) }
        if face == nil {
            let photo = if let photo = pet.photo { await app.photos.paper(photo, longestSide: 400) } else { nil as CGImage? }
            face = photo.map { .photo(Image(decorative: $0, scale: 1)) } ?? pet.kind.picture
        }
        return CardPDF(card: card, face: face ?? .paw, photos: photos).data(title: card.fileName)
    }
}
