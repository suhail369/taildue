import DesignSystem
import Domain
import SwiftUI

struct PetFormSheet: View {
    let form: PetForm

    var body: some View {
        switch form {
        case .details(let model): DetailsForm(model: model)
        case .allergy(let model): AllergyForm(model: model)
        case .note(let model): NoteForm(model: model)
        case .smallPrint(let model): SmallPrintForm(model: model)
        }
    }
}

/// What every form about a pet has around its fields: the title, the way out, and the button that says what is still missing.
struct FormSheet<Draft: Fillable, Content: View>: View {
    let model: FormModel<Draft>
    let title: Text
    /// "Save note", or what has to be done first.
    let action: Text
    var delete: LocalizedStringKey?
    /// Scrolls to the part with this ID when it opens, because a calendar opens below what is in view.
    var opened: String?
    /// A booklet photo to type from.
    /// The place of the field that is being typed in, where the button above the keyboard would cover it.
    var typing: String?
    var page: UUID?
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss
    @State private var isLeaving = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        NavigationStack {
            ScrollViewReader { sheet in
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.s6) {
                        title.font(.question).accessibilityAddTraits(.isHeader)
                        if let page, textSize.isAccessibilitySize { PagePanel(id: page, height: 210).clipShape(.rect(cornerRadius: Radius.md)) }
                        content
                        if let delete, !model.form.isNew { Button(delete) { model.send(.delete) }.buttonStyle(.wide(.quiet)).disabled(model.form.isSaving) }
                    }
                    .page()
                }
                .onChange(of: opened) { _, place in if let place { withAnimation { sheet.scrollTo(place, anchor: .bottom) } } }
                .onChange(of: typing) { _, place in if let place { withAnimation { sheet.scrollTo(place, anchor: UnitPoint(x: 0.5, y: 0.2)) } } }
            }
            .scrollDismissesKeyboard(.interactively)
            .modifier(PageAbove(id: page))
            .background(Color.ground)
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .cancellationAction) { cancel } }
            .bottomBar {
                if model.form.work == .failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) }
                Button { model.send(.save) } label: { action }.buttonStyle(.wide()).disabled(!model.form.canSave)
            }
        }
        // A swipe should not throw away what was typed.
        .interactiveDismissDisabled(model.form.isChanged)
        .onChange(of: model.isDone) { dismiss() }
    }

    private var cancel: some View {
        Button("Cancel") { if model.form.isChanged { isLeaving = true } else { dismiss() } }
            // An alert, because the other kind of question no longer shows "Keep editing" on newer phones.
            .alert("Leave without saving?", isPresented: $isLeaving) {
                Button("Leave without saving", role: .destructive) { dismiss() }
                Button("Keep editing", role: .cancel) {}
            } message: { Text("What you changed is not saved yet.") }
    }
}

/// A question with a few answers, one of which is always chosen.
struct ChoiceField<Value: Hashable>: View {
    let question: LocalizedStringKey
    let choices: [(title: LocalizedStringKey, value: Value)]
    let chosen: Value
    let choose: (Value) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(question).font(.rowTitle).accessibilityAddTraits(.isHeader)
            ChipRows {
                ForEach(choices, id: \.value) { choice in
                    Button(choice.title) { choose(choice.value) }
                        .buttonStyle(.chip(isOn: chosen == choice.value))
                        .accessibilityAddTraits(chosen == choice.value ? .isSelected : [])
                }
            }
        }
    }
}
