import DesignSystem
import Domain
import SwiftUI

struct NoteForm: View {
    @Bindable var model: FormModel<PetNote>
    @FocusState private var isTyping: Bool

    var body: some View {
        FormSheet(model: model, title: model.form.isNew ? Text("New note") : Text("Note from \(model.draft.day.long)"), action: model.draft.tidy.isComplete ? Text("Save note") : Text("Write something first"), delete: "Delete this note") {
            LabelledField("Note", text: $model.draft.text, kind: .text(lines: 4), isFocused: $isTyping)
        }
        // An older note is opened to read it, and the keyboard would cover half of it.
        .onAppear { if model.form.isNew { isTyping = true } }
    }
}

/// Newest first. Without notes there is no section, only "A note" in the list of what can be added.
struct NotesSection: View {
    let pet: Pet
    let add: () -> Void
    /// Nil for an archived pet.
    let edit: ((PetNote) -> Void)?
    @Environment(AppModel.self) private var app
    @State private var showsAll = false

    var body: some View {
        let notes = app.records.notes(of: pet.id), shown = showsAll || notes.count == 4 ? notes : Array(notes.prefix(3))
        if !notes.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                Beside {
                    Text("Notes").font(.cardTitle).accessibilityAddTraits(.isHeader).frame(maxWidth: .infinity, alignment: .leading)
                    if edit != nil { Button("Add", action: add).buttonStyle(.chip()).accessibilityLabel(Text("Add a note")) }
                }
                ForEach(shown) { note in
                    if let edit {
                        Button { edit(note) } label: { card(note) }.buttonStyle(.plain).accessibilityHint(Text("Opens it to change or delete it"))
                    } else {
                        card(note).accessibilityElement(children: .combine)
                    }
                }
                // Never for a single one, which takes no more room than the button.
                if shown.count < notes.count { Button("Show \(notes.count - shown.count) older") { showsAll = true }.buttonStyle(.wide(.quiet)) }
            }
        }
    }

    private func card(_ note: PetNote) -> some View {
        Opening(isOn: edit != nil) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: note.day.long).font(.detail).foregroundStyle(Color.textQuiet)
                // An archived pet's note cannot be opened, so all of it is here.
                Text(verbatim: note.text).lineLimit(edit == nil ? nil : 3)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .card()
        .contentShape(.rect)
    }
}
