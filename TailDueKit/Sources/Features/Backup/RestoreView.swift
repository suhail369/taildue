import DesignSystem
import Domain
import SwiftUI

/// Where the backup is, what is in it, and only then the button that changes something.
struct RestoreView: View {
    @Environment(AppModel.self) private var app

    private var state: RestoreMachine.State { app.backup.restore }

    var body: some View {
        Group {
            switch state.step {
            case .choosing: ChoosingPage(trouble: state.trouble)
            case .opening: OpeningPage()
            case .found, .replacing: FoundPage(state: state)
            case .done(let missingPhotos): DonePage(missingPhotos: missingPhotos)
            }
        }
        .background(Color.ground)
        .inlineTitle()
        // Leaving in the middle would hide whether it worked, and afterwards "back" would mean nothing.
        .navigationBarBackButtonHidden(state.isReplacing || isDone)
        .toolbar {
            if !state.isReplacing && !isDone { ToolbarItem(placement: .primaryAction) { Button("Close", systemImage: "xmark") { app.backup.page = nil } } }
        }
    }

    private var isDone: Bool { if case .done = state.step { true } else { false } }
}

private struct RestorePage<Content: View>: View {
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

private struct ChoosingPage: View {
    let trouble: RestoreMachine.Trouble?
    @Environment(AppModel.self) private var app
    @State private var isChoosingFolder = false
    @State private var isChoosingFile = false

    var body: some View {
        RestorePage(title: Text("Where is your backup?"), help: Text("First you see what is in it. Nothing changes until you agree.")) {
            if let trouble { WarningNote(trouble.text) }
            // Each picker belongs to its own button, because one view can only have one.
            choice("folder.fill", .tilePink, Text("The folder with automatic copies"), Text("The one you chose for TailDue, for example in iCloud Drive.")) { isChoosingFolder = true }
                .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) { picked($0.map(RestoreMachine.Source.folder)) }
            choice("doc.zipper", .tileYellow, Text("One backup file"), Text("A file you made yourself. Its name starts with TailDue and ends with zip.")) { isChoosingFile = true }
                .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [.zip, .json]) { picked($0.map(RestoreMachine.Source.file)) }
        }
    }

    private func choice(_ symbol: String, _ fill: Color, _ title: Text, _ help: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Labelled(badge: SymbolBadge(symbol, on: fill)) {
                title.font(.rowTitle)
                help.font(.detail).foregroundStyle(Color.textQuiet)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private func picked(_ result: Result<RestoreMachine.Source, any Error>) {
        if case .success(let source) = result { app.backup.send(.picked(source)) } else { app.backup.send(.notPicked) }
    }
}

private struct OpeningPage: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        RestorePage(title: Text("Opening the backup"), help: Text("A file in iCloud Drive may have to be downloaded first.")) {
            ProgressView().controlSize(.large).frame(maxWidth: .infinity).padding(Space.s8)
        }
        .bottomBar { Button("Cancel") { app.backup.send(RestoreMachine.Event.back) }.buttonStyle(.wide(.quiet)) }
    }
}

private struct FoundPage: View {
    let state: RestoreMachine.State
    @Environment(AppModel.self) private var app

    var body: some View {
        RestorePage(title: title, help: state.content.map { Text("Made on \($0.backup.made.dayAndTime)") }) {
            if state.content == nil, let trouble = state.trouble { WarningNote(trouble.text) }
            if let content = state.content {
                // Above the pets, because a long list would hide it.
                if !app.records.isEmpty { WarningNote(app.records.isReplaced) }
                PetsInBackup(records: content.backup.records)
                rest(content.backup.records, photos: content.backup.photos.count - content.missingPhotos, missing: content.missingPhotos)
            }
            VStack(spacing: Space.s2) {
                if state.copies.count > 1 { otherDays }
                if state.source != .beforeRestore {
                    Button("Look somewhere else") { app.backup.send(RestoreMachine.Event.back) }.buttonStyle(.wide(.quiet)).disabled(state.isReplacing)
                }
            }
        }
        .bottomBar {
            if state.trouble == .notReplaced { RestoreMachine.Trouble.notReplaced.text.font(.detail).foregroundStyle(Color.overdue) }
            if state.content != nil {
                Button { app.backup.send(.replace) } label: { state.isReplacing ? Text("Restoring") : app.records.isEmpty ? Text("Restore this backup") : Text("Replace with this backup") }
                    .buttonStyle(.wide())
                    .disabled(state.isReplacing)
            }
        }
    }

    private var title: Text {
        if state.content == nil { return state.copy.map { Text("The copy of \($0.day.long) cannot be read") } ?? Text("This copy cannot be read") }
        return state.source == .beforeRestore ? Text("Before the last restore") : Text("This is in the backup")
    }

    /// Photos come to the phone only with the restore, so until then every pet shows its animal.
    private func rest(_ records: Records, photos: Int, missing: Int) -> some View {
        let vets = records.vets.count, weights = records.weights.count, allergies = records.allergies.count, notes = records.notes.count
        return VStack(alignment: .leading, spacing: Space.s1) {
            if vets > 0 { vets == 1 ? Text("1 vet is in it too.") : Text("\(vets) vets are in it too.") }
            if weights > 0 { weights == 1 ? Text("1 weight is in it too.") : Text("\(weights) weights are in it too.") }
            if allergies > 0 { allergies == 1 ? Text("1 allergy is in it too.") : Text("\(allergies) allergies are in it too.") }
            if notes > 0 { notes == 1 ? Text("1 note is in it too.") : Text("\(notes) notes are in it too.") }
            if photos > 0 { photos == 1 ? Text("1 photo is in it too.") : Text("\(photos) photos are in it too.") }
            if missing > 0 { missing == 1 ? Text("1 photo is not in this backup and will be missing.") : Text("\(missing) photos are not in this backup and will be missing.") }
            // One day's file has no photos in it. They are next to it in the folder.
            if missing > 0, case .file(let file) = state.source, file.pathExtension == "json" { Text("To get the photos too, choose the folder instead of the file.") }
        }
        .foregroundStyle(Color.textQuiet)
    }

    private var otherDays: some View {
        Menu {
            ForEach(state.copies, id: \.self) { copy in
                Button { app.backup.send(.pickedCopy(copy)) } label: { if copy == state.copy { Label { copy.title } icon: { Image(systemName: "checkmark") } } else { copy.title } }
            }
        } label: { Text("Choose another day") }
            .buttonStyle(.wide(.second))
            .disabled(state.isReplacing)
    }
}

private struct PetsInBackup: View {
    let records: Records

    var body: some View {
        ForEach(records.petsByName) { pet in
            Labelled(badge: PetFace(pet)) {
                Text(verbatim: pet.name).font(.rowTitle)
                records.doseCount(of: pet.id).font(.detail).foregroundStyle(Color.textQuiet)
                if let archived = pet.archived { Text("Archived \(archived.short)").font(.detail).foregroundStyle(Color.textQuiet) }
            }
            .card()
            .accessibilityElement(children: .combine)
        }
    }
}

private struct DonePage: View {
    let missingPhotos: Int
    @Environment(AppModel.self) private var app

    var body: some View {
        let pets = app.records.petsByName.filter { $0.archived == nil }
        ScrollView {
            SavedPark(isHappy: missingPhotos == 0, title: missingPhotos == 0 ? Text("Done!") : Text("Restored"), detail: Text("Your records are back"), pets: pets.map { .init(app.photos.picture(of: $0), color: $0.tint.color) }) {} content: { content }
        }
        .bottomBar { Button("Done") { app.backup.page = nil }.buttonStyle(.wide()) }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            PetsInBackup(records: app.records)
            VStack(alignment: .leading, spacing: Space.s2) {
                if missingPhotos == 1 { Text("1 photo was not in the backup.") }
                if missingPhotos > 1 { Text("\(missingPhotos) photos were not in the backup.") }
                if app.remindersAreMissing { Text("Reminders are off. You can turn them on in the due list.") } else if app.permission == .on { Text("Reminders are set again.") }
                if let folder = app.backup.copies.folder { Text("New copies are saved in the folder “\(folder.name)”.") } else { Text("No folder is chosen for new copies. You can choose one in Backup.") }
            }
            .foregroundStyle(Color.textQuiet)
        }
    }
}
