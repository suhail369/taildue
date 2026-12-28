import DesignSystem
import SwiftUI

/// Asked once, below the list, because nothing is wrong yet.
struct BackupOfferCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Label("Keep a copy of your records", systemImage: "folder.fill").font(.rowTitle)
                Text("They are only on this phone. If the app is deleted or the phone is lost, you can lose them all.").font(.detail).foregroundStyle(Color.textQuiet)
            }
            VStack(spacing: Space.s2) {
                Button("Set up backup") { app.backup.page = .overview }.buttonStyle(.wide(.second))
                Button("Not now") { app.backup.answerOffer() }.buttonStyle(.wide(.quiet))
            }
        }
        .card()
    }
}

/// The owner counts on these copies, so a copy that failed is said on the first screen.
struct BackupTroubleCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        if let trouble = app.backup.copies.trouble, trouble != .notUsable, !app.backup.copies.isSaving {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Label("The last copy was not saved", systemImage: "exclamationmark.circle").font(.rowTitle)
                    trouble.text.font(.detail).foregroundStyle(Color.textQuiet)
                }
                Button("Open Backup") { app.backup.page = .overview }.buttonStyle(.wide(.second))
            }
            .card()
        }
    }
}
