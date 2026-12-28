import Domain
import Foundation
import Observation

/// Carries out what `WeightMachine` decides.
@Observable final class WeightModel: Identifiable {
    private(set) var state: WeightMachine.State
    private(set) var isDone = false
    let app: AppModel
    @ObservationIgnored private let done: (WeightMachine.Outcome) -> Void
    @ObservationIgnored private var undo: [Records.Change] = []

    private static var separator: String { Locale.autoupdatingCurrent.decimalSeparator ?? "." }

    init(for pet: Pet, app: AppModel, done: @escaping (WeightMachine.Outcome) -> Void) {
        state = WeightMachine.new(id: app.clock.newID(), for: pet.id, today: app.today, unit: .ofThisPhone, separator: WeightModel.separator)
        (self.app, self.done) = (app, done)
    }

    init(changing weight: Weight, app: AppModel, done: @escaping (WeightMachine.Outcome) -> Void) {
        state = WeightMachine.change(weight, unit: .ofThisPhone, separator: WeightModel.separator)
        (self.app, self.done) = (app, done)
    }

    var isSaving: Bool { if case .saving = state.work { true } else { false } }
    /// The weight that a new one follows on.
    var before: Weight? { app.records.weight(of: state.pet, before: state.day, except: state.id) }

    func send(_ event: WeightMachine.Event) {
        let (next, effects) = WeightMachine.handle(event, in: state, context: .init(clock: app.clock, records: app.records))
        state = next
        for effect in effects {
            switch effect {
            case .store(let changes, let request):
                undo = app.records.undo(of: changes)
                Task {
                    do {
                        try await app.save(changes)
                        send(.stored(request))
                    } catch { send(.notStored(request)) }
                }
            case .finish(let outcome):
                switch outcome {
                case .saved(let weight): app.tell(String(localized: "\(state.unit.text(weight.grams)) saved"), undo: undo)
                case .deleted(let weight): app.tell(String(localized: "\(state.unit.text(weight.grams)) deleted"), undo: undo)
                case .unchanged: break
                }
                isDone = true
                done(outcome)
            }
        }
    }
}
