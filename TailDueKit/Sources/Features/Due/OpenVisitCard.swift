import DesignSystem
import Domain
import SwiftUI

/// A visit that was not finished. It says that nothing of it is recorded, because the list below still shows everything as due.
struct OpenVisitCard: View {
    let visit: VisitMachine.State
    @Environment(AppModel.self) private var app
    @State private var isDeleting = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Labelled(badge: SymbolBadge("pencil.line", color: .ink, fill: .inkSoft)) {
                Text("Unfinished visit").font(.rowTitle)
                if !names.isEmpty { Text(verbatim: names).font(.detail).foregroundStyle(Color.textQuiet) }
                (visit.day.map { Text("\($0.long). Nothing is recorded yet.") } ?? Text("Nothing is recorded yet.")).font(.detail).foregroundStyle(Color.textQuiet)
            }
            Beside {
                Button("Continue") { app.goOn(with: visit) }.buttonStyle(.wide(.second))
                Button("Delete") { isDeleting = true }.buttonStyle(.wide(.quiet))
            }
        }
        .card()
        .alert("Delete the unfinished visit?", isPresented: $isDeleting) {
            Button("Delete", role: .destructive) { app.dropVisit(visit.id) }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Only what you entered for this visit is deleted. Your records stay as they are.") }
    }

    private var names: String { visit.order.filter(visit.pets.contains).compactMap { app.records.pets[$0]?.name }.formatted(.list(type: .and)) }
}
