import DesignSystem
import Domain
import SwiftUI

/// One vaccine or treatment. The newest dose is a sticker, and older ones are steps on a line below it.
struct ItemSection: View {
    let item: TrackedItem
    let pet: Pet
    @Environment(AppModel.self) private var app
    @State private var adder = BookletAdder()
    /// The dose that gets a photo.
    @State private var dose: Dose?
    @State private var isChoosing = false
    @State private var saveFailed = false

    private var isHere: Bool { pet.archived == nil }
    private var color: PetColor { isHere ? pet.tint.color : .ready(.petSlate) }

    var body: some View {
        let doses = app.records.doses(of: item.id), next = app.records.nextDue(of: item)
        VStack(alignment: .leading, spacing: Space.s3) {
            // The pet is already at the top of the page, so its place on the sticker shows what the item is.
            DoseSticker(title: .filled(Text(verbatim: item.title)), detail: item.kind == .vaccine ? Text("Vaccine") : Text("Treatment"), color: color,
                        nextDue: isHere ? .filled(next.map { Text($0.short) } ?? Text("Not entered")) : .none, mark: doses.first.map { .given(Text($0.given.short)) } ?? .notYet) {
                SymbolBadge(item.symbol, color: .ink, fill: .surface)
            }
            .accessibilityAddTraits(.isHeader)
            if let vet = doses.first?.vet { Label("Given by \(vet)", systemImage: "stethoscope").font(.detail).foregroundStyle(Color.textQuiet) }
            let entry = app.list.entries.first { $0.item.id == item.id }
            if let entry, entry.state != .later || entry.unanswered != nil { DueTags(entry: entry) }
            if let newest = doses.first, let photo = newest.photo { photoRow(photo, of: newest) }
            AdderNote(state: adder.state)
            // An empty list would still take up room.
            if doses.count > 1 { older(Array(doses.dropFirst())) }
            if isHere {
                ChipRows {
                    Button("Record as given") { app.record(item, for: pet) }
                    Button(next == nil ? "Add the next date" : "Change the date") { app.setDate(of: item, for: pet) }
                    if let entry { visitChip(entry) }
                    if let newest = doses.first, newest.photo == nil { Button("Add a photo", systemImage: "photo.badge.plus") { choose(for: newest) } }
                }
                .buttonStyle(.chip())
            }
        }
        .padding(.top, Space.s4)
        .photoChoice(isOpen: $isChoosing, for: pet.id, current: nil, adder: adder) { if let photo = $0 { link(photo) } }
        .alert("Could not save. Nothing was changed.", isPresented: $saveFailed) {}
    }

    @ViewBuilder private func visitChip(_ entry: DueEntry) -> some View {
        if entry.unanswered != nil { Button("Was it given?") { app.openVisit(for: entry) } }
        else if entry.isBooked { Button("Change the visit") { app.openVisit(for: entry) } }
        else { Button("Booked for…") { app.pickVisitDay(for: item) } }
    }

    private func older(_ doses: [Dose]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(doses) { dose in
                DoseStep(title: Text(dose.given.long), detail: dose.vet.map { Text("Given by \($0)") } ?? Text("Given"), continues: dose.id != doses.last?.id) {
                    if let photo = dose.photo {
                        NavigationLink(value: OpenPhoto(photo: photo, dose: dose.id)) { SmallPage(id: photo).frame(width: 44, height: 44) }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Photo of the dose of \(dose.given.long)"))
                    } else if isHere {
                        Button { choose(for: dose) } label: { Image(systemName: "photo.badge.plus").foregroundStyle(Color.ink).dynamicTypeSize(...DynamicTypeSize.accessibility1).frame(width: 44, height: 44).contentShape(.rect) }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Add a photo to the dose of \(dose.given.long)"))
                    }
                }
            }
        }
    }

    // MARK: Photos

    private func photoRow(_ photo: UUID, of dose: Dose) -> some View {
        NavigationLink(value: OpenPhoto(photo: photo, dose: dose.id)) {
            Labelled(badge: SmallPage(id: photo).frame(width: 64, height: 64)) {
                Text("Photo of this dose").font(.rowTitle)
                Text("Tap to read it").font(.detail).foregroundStyle(Color.textQuiet)
            }
        }
        .buttonStyle(.plain)
    }

    private func choose(for dose: Dose) { (self.dose, isChoosing) = (dose, true) }

    private func link(_ photo: UUID) {
        // Looked up again, because it may have changed while the photo was being added.
        guard var dose = dose.flatMap({ app.records.doses[$0.id] }) else { return }
        dose.photo = photo
        Task { do { try await app.save([.saveDose(dose)]) } catch { saveFailed = true } }
    }
}
