import DesignSystem
import Domain
import SwiftUI

struct VetMark: View {
    var body: some View { SymbolBadge("stethoscope", color: .ink, fill: .inkSoft) }
}

/// Adding a vet or changing one. Both ways of adding end in the same form.
struct VetSheet: View {
    let model: VetModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                switch model.state.step {
                case .start: StartPage(model: model)
                case .known(let vet, _): KnownPage(model: model, id: vet)
                case .number: MainPage(model: model, title: Text("Which number should Call use?"), note: model.state.draft.phones.count == 2 ? Text("Both numbers are saved.") : Text("All numbers are saved."),
                                       choices: model.state.draft.phones.map { ($0.number, $0.label) }) { .mainPhone($0) }
                case .address: MainPage(model: model, title: Text("Which address should Directions use?"), note: model.state.draft.addresses.count == 2 ? Text("Both addresses are saved.") : Text("All addresses are saved."),
                                        choices: model.state.draft.addresses.map { ($0, "") }) { .mainAddress($0) }
                case .form: VetFormView(model: model)
                }
            }
            .background(Color.ground)
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        // A swipe should not throw away what was typed.
        .interactiveDismissDisabled(model.state.step == .form)
        .onChange(of: model.isDone) { dismiss() }
    }
}

/// A question on top, and below it whatever answers it.
private struct VetPage<Content: View>: View {
    let title: Text
    var help: Text?
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    title.font(.question).accessibilityAddTraits(.isHeader)
                    help?.foregroundStyle(Color.textQuiet)
                }
                content
            }
            .page()
        }
    }
}

private struct StartPage: View {
    let model: VetModel
    @State private var isPicking = false

    /// Vets that are saved already, for a pet that has another usual vet or none.
    private var saved: [Vet] { model.pet.map { pet in model.app.records.vetsByName.filter { $0.id != pet.usualVet } } ?? [] }

    var body: some View {
        VetPage(title: model.pet.map { Text("Who is \($0.name)’s usual vet?") } ?? Text("Add a vet"), help: model.pet == nil ? nil : Text("The one you call to book a visit.")) {
            if model.state.work == .failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) }
            ForEach(saved) { vet in
                Button { model.send(.use(vet.id)) } label: { VetLabel(vet: vet).card().contentShape(.rect) }.buttonStyle(.plain).disabled(model.isSaving)
            }
            if !saved.isEmpty { Text("Another vet").font(.cardTitle).accessibilityAddTraits(.isHeader).padding(.top, Space.s2) }
            VStack(alignment: .leading, spacing: Space.s2) {
                Button("Choose from Contacts", systemImage: "person.crop.circle") { isPicking = true }.buttonStyle(.wide())
                Text("TailDue gets only the contact you pick, never the whole list.").font(.detail).foregroundStyle(Color.textQuiet)
            }
            Button("Enter details") { model.send(.byHand) }.buttonStyle(.wide(.second))
        }
        .contactPicker(isOpen: $isPicking) { model.send(.contact($0)) }
    }
}

private struct KnownPage: View {
    let model: VetModel
    let id: UUID

    var body: some View {
        if let vet = model.app.records.vets[id] {
            VetPage(title: Text("This number is already saved"), help: Text("It belongs to a vet you have.")) {
                VetLabel(vet: vet).card()
                VStack(spacing: Space.s2) {
                    if model.state.work == .failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) }
                    Button("Use \(vet.title)") { model.send(.use(id)) }.buttonStyle(.wide())
                    Button("Add as a new vet") { model.send(.asNew) }.buttonStyle(.wide(.second))
                }
                .disabled(model.isSaving)
            }
        }
    }
}

/// Which of several numbers or addresses is the main one.
private struct MainPage: View {
    let model: VetModel
    let title: Text
    let note: Text
    let choices: [(text: String, label: String)]
    let answer: (Int) -> VetMachine.Event

    var body: some View {
        VetPage(title: title, help: note) {
            VStack(spacing: Space.s2) {
                ForEach(choices.indices, id: \.self) { index in
                    Button { model.send(answer(index)) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: choices[index].text).font(.rowTitle)
                            if !choices[index].label.isEmpty { Text(verbatim: choices[index].label).font(.detail) }
                        }
                        .padding(.horizontal, Space.s2)
                    }
                    .buttonStyle(.tile(isOn: false, alignment: .leading))
                }
            }
        }
    }
}

/// Name and clinic beside the mark that stands for a vet.
struct VetLabel<Extra: View>: View {
    let vet: Vet
    @ViewBuilder let extra: Extra

    var body: some View {
        Labelled(badge: VetMark()) {
            Text(verbatim: vet.title).font(.rowTitle)
            if let place = vet.place { Text(verbatim: place).font(.detail).foregroundStyle(Color.textQuiet) }
            extra
        }
    }
}

extension VetLabel where Extra == EmptyView {
    init(vet: Vet) { self.init(vet: vet) { EmptyView() } }
}
