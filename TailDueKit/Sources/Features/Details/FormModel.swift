import Domain
import Foundation
import Observation

/// Carries out what `FormMachine` decides.
@Observable final class FormModel<Draft: Fillable>: Identifiable {
    private(set) var form: FormMachine<Draft>
    private(set) var isDone = false
    let app: AppModel
    @ObservationIgnored private let news: (FormMachine<Draft>.Outcome) -> String?
    @ObservationIgnored private var undo: [Records.Change] = []

    init(_ draft: Draft, isNew: Bool, app: AppModel, news: @escaping (FormMachine<Draft>.Outcome) -> String?) {
        (form, self.app, self.news) = (FormMachine(draft, isNew: isNew), app, news)
    }

    var draft: Draft {
        get { form.draft }
        set { send(.edit(newValue)) }
    }

    func send(_ event: FormMachine<Draft>.Event) {
        for effect in form.handle(event, newID: app.clock.newID) {
            switch effect {
            case .store(let changes, let request):
                undo = app.records.undo(of: changes)
                Task {
                    do {
                        try await app.save(changes, keepingPhotos: true)
                        send(.stored(request))
                    } catch { send(.notStored(request)) }
                }
            case .finish(let outcome):
                if let text = news(outcome) { app.tell(text, undo: undo) }
                isDone = true
            }
        }
    }
}

/// The forms that a pet's page opens. Only one is open at a time.
enum PetForm: Identifiable {
    case details(FormModel<DetailsDraft>), allergy(FormModel<Allergy>), note(FormModel<PetNote>), smallPrint(FormModel<Dose>)

    var id: ObjectIdentifier {
        switch self {
        case .details(let model): ObjectIdentifier(model)
        case .allergy(let model): ObjectIdentifier(model)
        case .note(let model): ObjectIdentifier(model)
        case .smallPrint(let model): ObjectIdentifier(model)
        }
    }

    static func details(of pet: Pet, app: AppModel) -> PetForm {
        .details(FormModel(DetailsDraft(pet), isNew: false, app: app) { $0 == .unchanged ? nil : String(spoken: "Details saved") })
    }

    static func allergy(_ old: Allergy? = nil, of pet: Pet, app: AppModel) -> PetForm {
        .allergy(FormModel(old ?? Allergy(id: app.clock.newID(), petID: pet.id, added: app.clock.now()), isNew: old == nil, app: app) {
            switch $0 {
            case .added: String(spoken: "Allergy added")
            case .saved: String(spoken: "Allergy saved")
            case .deleted: String(spoken: "Allergy deleted")
            case .unchanged: nil
            }
        })
    }

    static func smallPrint(of dose: Dose, app: AppModel) -> PetForm {
        .smallPrint(FormModel(dose, isNew: false, app: app) { $0 == .unchanged ? nil : String(spoken: "Dose saved") })
    }

    static func note(_ old: PetNote? = nil, of pet: Pet, app: AppModel) -> PetForm {
        .note(FormModel(old ?? PetNote(id: app.clock.newID(), petID: pet.id, day: app.today, recorded: app.clock.now()), isNew: old == nil, app: app) {
            switch $0 {
            case .added: String(spoken: "Note added")
            case .saved: String(spoken: "Note saved")
            case .deleted: String(spoken: "Note deleted")
            case .unchanged: nil
            }
        })
    }
}
