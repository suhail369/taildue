import DesignSystem
import Domain
import Observation
import PhotosUI
import SwiftUI

/// Carries out what `BookletImport` decides. The phone's own picker runs outside the app, so TailDue gets only the chosen photos
/// and needs no permission. The work goes on when the owner leaves the screen.
@Observable final class BookletAdder {
    private(set) var state = BookletImport()
    @ObservationIgnored private var items: [PhotosPickerItem] = []
    @ObservationIgnored private var finished: ([UUID]) -> Void = { _ in }

    /// `finished` gets the photos that are in the booklet now. The ones that failed are counted in `state`.
    func add(_ chosen: [PhotosPickerItem], to pet: UUID, app: AppModel, finished: @escaping ([UUID]) -> Void = { _ in }) {
        guard !chosen.isEmpty else { return }
        items = state.isAdding ? items + chosen : chosen
        self.finished = finished
        send(.chosen(chosen.count), pet, app)
    }

    private func send(_ event: BookletImport.Event, _ pet: UUID, _ app: AppModel) {
        for effect in state.handle(event, for: pet, clock: app.clock) {
            switch effect {
            case .keep(let index, let id):
                let item = items[index]
                Task {
                    let picture = try? await item.loadTransferable(type: Data.self)
                    let isKept = if let picture { await app.photos.keepPage(picture, as: id) } else { false }
                    send(isKept ? .kept(id) : .notKept(id), pet, app)
                }
            case .store(let photo):
                Task {
                    let isStored = (try? await app.save([.savePhoto(photo)])) != nil
                    send(isStored ? .stored(photo.id) : .notStored(photo.id), pet, app)
                }
            case .remove(let id): Task { await app.photos.remove(id) }
            case .finish(let photos):
                items = []
                finished(photos)
            }
        }
    }
}

/// How far the adding is, and how many did not work. Nothing at all when there is nothing to say.
struct AdderNote: View {
    let state: BookletImport

    var body: some View {
        if state.isAdding {
            HStack(spacing: Space.s2) {
                ProgressView()
                state.chosen == 1 ? Text("Adding the photo") : Text("Adding photo \(state.current) of \(state.chosen)")
            }
            .font(.detail)
            .foregroundStyle(Color.textQuiet)
            .accessibilityElement(children: .combine)
        } else if state.failed > 0 {
            (state.failed == 1 ? Text("1 photo could not be added. Try it again.") : Text("\(state.failed) photos could not be added. Try them again."))
                .font(.detail)
                .foregroundStyle(Color.overdue)
        }
    }
}
