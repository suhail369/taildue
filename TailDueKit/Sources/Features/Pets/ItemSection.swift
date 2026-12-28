import DesignSystem
import Domain
import SwiftUI

/// One vaccine or treatment. The newest dose is a sticker, and older ones are steps on a line below it.
struct ItemSection: View {
    let item: TrackedItem
    let pet: Pet
    @Environment(AppModel.self) private var app

    private var isHere: Bool { pet.archived == nil }

    var body: some View {
        let doses = app.records.doses(of: item.id), next = app.records.nextDue(of: item)
        VStack(alignment: .leading, spacing: Space.s3) {
            if let newest = doses.first {
                DoseSticker(title: Text(verbatim: item.title), corner: item.kind == .vaccine ? Text("Vaccine") : Text("Treatment"), color: isHere ? pet.tint.color : .petSlate,
                            nextDue: isHere ? next.map { Text($0.short) } ?? Text("Not entered") : nil, stamp: Text(newest.given.short))
                    .accessibilityAddTraits(.isHeader)
            } else {
                Text(verbatim: item.title).font(.cardTitle).accessibilityAddTraits(.isHeader)
                if let next { DoseStep(.next, title: Text(next.long), detail: Text("Not given yet")) }
            }
            if let state = app.list.entries.first(where: { $0.item.id == item.id })?.state, state != .later { state.tag }
            older(Array(doses.dropFirst()))
            if isHere {
                ChipRows {
                    Button("Record as given") { app.record(item, for: pet) }
                    Button(next == nil ? "Add the next date" : "Change the date") { app.setDate(of: item, for: pet) }
                }
                .buttonStyle(.chip())
            }
        }
        .padding(.top, Space.s4)
    }

    private func older(_ doses: [Dose]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(doses) { DoseStep(.given, title: Text($0.given.long), detail: Text("Given"), continues: $0.id != doses.last?.id) }
        }
    }
}
