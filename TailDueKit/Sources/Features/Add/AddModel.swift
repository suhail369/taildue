import Domain
import Foundation
import Observation

/// Carries out what `AddMachine` decides.
@Observable public final class AddModel: Identifiable {
    private(set) var state: AddMachine.State
    let app: AppModel
    let pages = BookletAdder()
    var isChoosingPhoto = false

    /// What else the owner ticked on the same reminder. Closing leaves it due.
    private(set) var waiting: [AddMachine.State]

    init(_ start: AddMachine.State, app: AppModel, then waiting: [AddMachine.State] = []) { (state, self.app, self.waiting) = (start, app, waiting) }

    func goOn() { if !waiting.isEmpty { state = waiting.removeFirst() } }

    var missing: AddMachine.Missing? {
        let missing = AddMachine.missing(state, today: app.today, records: app.records)
        // Saving before the photo is there would leave the dose without it.
        let waits = pages.state.isAdding && (state.step == .next || state.step == .record)
        return waits && (missing == nil || missing == .dose(.nextInPast)) ? .photo : missing
    }
    /// The next date has passed and nothing else is wrong. The owner has to say that this is right.
    var isMissed: Bool { missing == .dose(.nextInPast) }
    /// The last dose already recorded of the same item.
    var newest: Day? { AddMachine.newest(state, app.records) }
    var isSaving: Bool { if case .saving = state.work { true } else { false } }

    func send(_ event: AddMachine.Event) {
        let (next, effects) = AddMachine.handle(event, in: state, context: .init(clock: app.clock, records: app.records))
        state = next
        for effect in effects {
            switch effect {
            case .store(let changes, let request):
                Task {
                    do {
                        try await app.save(changes)
                        send(.stored(request))
                    } catch {
                        send(.notStored(request))
                    }
                }
            case .keepDraft(let draft, let pet): app.keep(draft, for: pet)
            case .dropDraft(let pet): app.keep(nil, for: pet)
            case .close: close()
            }
        }
    }

    func close() { app.adding = nil }
}
