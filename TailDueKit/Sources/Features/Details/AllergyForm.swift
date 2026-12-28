import DesignSystem
import Domain
import SwiftUI

struct AllergyForm: View {
    @Bindable var model: FormModel<Allergy>
    @FocusState private var isTyping: Bool

    var body: some View {
        FormSheet(model: model, title: model.form.isNew ? Text("New allergy") : Text("Allergy"), action: model.draft.tidy.isComplete ? Text("Save allergy") : Text("Type what it is first"), delete: "Delete this allergy") {
            LabelledField("Allergic to", text: $model.draft.what, kind: .word, isFocused: $isTyping)
            // Starts with one line, so the answers below still show above the keyboard.
            LabelledField("What happened?", text: $model.draft.happened, kind: .text(lines: 1))
            ChoiceField(question: "How serious was it?", choices: [("Mild", .mild), ("Serious", .serious), ("Not sure", nil)], chosen: model.draft.level) { model.draft.level = $0 }
            if let pet = model.app.records.pets[model.draft.petID] {
                Text("Shown at the top of \(pet.name)’s page and on the vaccination card.").font(.detail).foregroundStyle(Color.textQuiet)
            }
        }
        .onAppear { if model.form.isNew { isTyping = true } }
    }
}

/// The first thing on a pet's page, never folded away.
struct AllergyCards: View {
    let pet: Pet
    /// Nil for an archived pet.
    let edit: ((Allergy) -> Void)?
    @Environment(AppModel.self) private var app

    var body: some View {
        ForEach(app.records.allergies(of: pet.id)) { allergy in
            if let edit {
                Button { edit(allergy) } label: { card(allergy) }.buttonStyle(.plain).accessibilityHint(Text("Opens it to change or delete it"))
            } else {
                card(allergy).accessibilityElement(children: .combine)
            }
        }
    }

    private func card(_ allergy: Allergy) -> some View {
        Opening(isOn: edit != nil) {
            Labelled(badge: SymbolBadge("exclamationmark.triangle.fill", color: .overdue, fill: .overdueSoft)) {
                Text("Allergic to \(allergy.what)").font(.rowTitle)
                if !allergy.happened.isEmpty { Text(verbatim: allergy.happened).font(.detail).foregroundStyle(Color.textQuiet) }
                switch allergy.level {
                case .serious: StatusTag(Text("Serious"), icon: "exclamationmark.circle", tone: .overdue)
                case .mild: StatusTag(Text("Mild"), icon: "circle", tone: .plain)
                case nil: EmptyView()
                }
            }
        }
        .card()
        .contentShape(.rect)
    }
}
