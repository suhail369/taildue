import DesignSystem
import Domain
import SwiftUI

/// The city licence on the pet's page: the newest one as a sticker, and the ones before it as steps below.
struct LicenceSection: View {
    let item: TrackedItem
    let pet: Pet
    @Environment(AppModel.self) private var app

    private var isHere: Bool { pet.archived == nil }

    var body: some View {
        let papers = app.records.doses(of: item.id), ends = app.records.nextDue(of: item), hasRunOut = ends.map { $0 < app.today } ?? false
        VStack(alignment: .leading, spacing: Space.s3) {
            DoseSticker(title: .filled(Text(verbatim: item.title)), detail: Text("Licence"), color: isHere ? pet.tint.color : .ready(.petSlate),
                        dueTitle: hasRunOut ? Text("Ran out") : Text("Runs out"), nextDue: isHere ? .filled(ends.map { Text($0.short) } ?? Text("Not entered")) : .none,
                        // The day on the paper itself is not asked for, so the stamp says only what the app knows.
                        stampTitle: Text("Added"), mark: papers.first.map { .given(Text($0.given.short)) } ?? .notYet) {
                SymbolBadge(item.symbol, color: .ink, fill: .surface)
            }
            .accessibilityAddTraits(.isHeader)
            if let entry = app.list.entries.first(where: { $0.item.id == item.id }), entry.state != .later { entry.tag }
            if let newest = papers.first, let photo = newest.photo { PhotoRow(title: Text("Photo of the licence"), photo: photo, dose: newest.id) }
            // An empty list would still take up room.
            if papers.count > 1 { older(Array(papers.dropFirst())) }
            if isHere {
                ChipRows {
                    Button("Record renewal") { app.renewLicence(of: pet) }
                    Button("Change the licence") { app.changeLicence(item) }
                }
                .buttonStyle(.chip())
            }
        }
        .padding(.top, Space.s4)
    }

    private func older(_ papers: [Dose]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(papers) { paper in
                DoseStep(title: paper.nextDue.map { Text("Until \($0.long)") } ?? Text("Not entered"), details: [Text("Older licence")], continues: paper.id != papers.last?.id) {
                    if let photo = paper.photo {
                        NavigationLink(value: OpenPhoto(photo: photo, dose: paper.id)) { SmallPage(id: photo).frame(width: 44, height: 44) }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Photo of an older licence"))
                    }
                }
            }
        }
    }
}
