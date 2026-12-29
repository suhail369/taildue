import DesignSystem
import Domain
import SwiftUI

/// The pages that open over the app. A new phone goes straight to restoring.
struct BackupPages: View {
    let page: BackupModel.Page
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack {
            switch page {
            case .overview: BackupView()
            case .restore: RestoreView()
            }
        }
    }
}

struct BackupView: View {
    @Environment(AppModel.self) private var app
    @State private var isRestoring = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Labelled(badge: SymbolBadge("folder.fill", on: .tilePink)) { Text("Backup").font(.screenTitle).accessibilityAddTraits(.isHeader) }
                if app.backup.copies.folder == nil {
                    Text("Your records are only on this phone. Apart from the phone’s own backup, a copy is the only way to get them back if the app is deleted or the phone is lost.")
                } else {
                    Text("If the app is deleted or the phone is lost, a copy brings your records back.")
                }
                FolderCard()
                FileCard()
                restoreCard
                Text("Backup files are not locked. Anyone who has one can read it, so keep them somewhere private.").font(.detail).foregroundStyle(Color.textQuiet)
            }
            .page()
        }
        .background(Color.ground)
        .inlineTitle()
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Close", systemImage: "xmark") { app.backup.page = nil } } }
        .navigationDestination(isPresented: $isRestoring) { RestoreView() }
        .task { await app.backup.findKept() }
    }

    private var restoreCard: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s1) {
                IconTitle(Text("Bring records back"), "arrow.counterclockwise", on: .tileGreen)
                Text("First you see what is in the backup. Nothing changes until you agree.").foregroundStyle(Color.textQuiet)
            }
            VStack(spacing: Space.s2) {
                Button("Restore a backup") { restore(nil) }.buttonStyle(.wide(.second))
                if app.backup.keptBeforeRestore != nil {
                    Button("Undo the last restore") { restore(.beforeRestore) }.buttonStyle(.wide(.quiet))
                }
            }
        }
        .card()
    }

    private func restore(_ source: RestoreMachine.Source?) {
        app.backup.send(RestoreMachine.Event.back)
        if let source { app.backup.send(.picked(source)) }
        isRestoring = true
    }
}

/// Copies the app saves by itself, once it has a folder.
private struct FolderCard: View {
    @Environment(AppModel.self) private var app
    @State private var isChoosing = false

    var body: some View {
        let copies = app.backup.copies
        VStack(alignment: .leading, spacing: Space.s4) {
            IconTitle(Text("Automatic copies"), "arrow.triangle.2.circlepath", on: .petSky)
            if let folder = copies.folder {
                Labelled(badge: SymbolBadge("folder.fill", on: .tilePink)) {
                    Text(verbatim: folder.name).font(.rowTitle)
                    copies.status.font(.detail).foregroundStyle(Color.textQuiet)
                }
                .accessibilityElement(children: .combine)
                if copies.trouble == nil {
                    Text("A copy is saved when you open or leave the app and something has changed. If the folder is in iCloud Drive, the phone uploads it by itself. The app cannot see when that is done.")
                        .font(.detail).foregroundStyle(Color.textQuiet)
                }
            } else {
                Text("Choose a folder once, and the app saves a copy there whenever something has changed.")
                Text("A folder in iCloud Drive is best, because it is still there if the phone is lost. A folder on this phone only helps if the app is deleted.")
                    .font(.detail).foregroundStyle(Color.textQuiet)
            }
            if let trouble = copies.trouble, !copies.isSaving { WarningNote(trouble.text) }
            buttons(copies)
        }
        .card()
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.folder]) { result in
            if case .success(let folder) = result { app.backup.choose(folder) }
        }
    }

    private func buttons(_ copies: BackupMachine.State) -> some View {
        VStack(spacing: Space.s2) {
            if copies.folder == nil {
                Button("Choose a folder") { isChoosing = true }.buttonStyle(.wide())
            } else {
                if let trouble = copies.trouble, !trouble.needsFolder {
                    Button("Try again") { app.backup.copyIfNeeded() }.buttonStyle(.wide()).disabled(copies.isSaving)
                }
                Button("Choose another folder") { isChoosing = true }.buttonStyle(.wide(copies.trouble?.needsFolder == true ? .main : .second))
                Button("Stop saving copies") { app.backup.turnOff() }.buttonStyle(.wide(.quiet))
            }
        }
    }
}

private struct FileCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let work = app.backup.file.work
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s1) {
                IconTitle(Text("One file with everything"), "doc.zipper", on: .tileYellow)
                Text("All records and photos, for example to move to a new phone.").foregroundStyle(Color.textQuiet)
            }
            if work == .failed { WarningNote(Text("The file could not be made. Free up some space, then try again.")) }
            Button { app.backup.makeFile() } label: { isMaking(work) ? Text("Making the file") : Text("Make a backup file") }
                .buttonStyle(.wide(.second))
                .disabled(isMaking(work))
        }
        .card()
        .sheet(item: Binding(get: { if case .ready(let url) = work { ReadyFile(url: url) } else { nil } }, set: { if $0 == nil { app.backup.fileWasHandedOver() } })) { ShareSheet($0.url) }
    }

    private struct ReadyFile: Identifiable {
        let url: URL
        var id: URL { url }
    }

    private func isMaking(_ work: SharedBackup.Work) -> Bool { if case .making = work { true } else { false } }
}
