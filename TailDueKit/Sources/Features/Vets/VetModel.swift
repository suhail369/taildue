import DesignSystem
import Domain
import Foundation
import Observation
import SwiftUI

/// Carries out what `VetMachine` decides.
@Observable public final class VetModel: Identifiable {
    private(set) var state: VetMachine.State
    private(set) var isDone = false
    let app: AppModel
    @ObservationIgnored private let done: (UUID) -> Void
    @ObservationIgnored private var undo: [Records.Change] = []

    init(_ start: VetMachine.State, app: AppModel, done: @escaping (UUID) -> Void = { _ in }) { (state, self.app, self.done) = (start, app, done) }

    /// The pet it was opened for, such as from "Add your vet".
    var pet: Pet? { state.pet.flatMap { app.records.pets[$0] } }
    var isSaving: Bool { if case .saving = state.work { true } else { false } }

    func send(_ event: VetMachine.Event) {
        let (next, effects) = VetMachine.handle(event, in: state, context: .init(clock: app.clock, records: app.records))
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
            case .finish(let vet, let isChanged):
                if isChanged, let vet = app.records.vets[vet] { app.tell(String(localized: "\(vet.title) saved"), undo: undo) }
                isDone = true
                done(vet)
            }
        }
    }
}

extension View {
    func vetSheet(_ model: Binding<VetModel?>) -> some View {
        sheet(item: model) { VetSheet(model: $0).holdsTheScreen().tint(.ink).foregroundStyle(Color.text) }
    }
}
