import DesignSystem
import Domain
import SwiftUI

/// One vaccine or treatment: its two newest doses as stickers on a path, and at the end of it the place for the next one.
struct ItemSection: View {
    let item: TrackedItem
    let pet: Pet
    /// Opens the batch number and the product name of a dose.
    let edit: (Dose) -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var adder = BookletAdder()
    /// The dose that gets a photo.
    @State private var dose: Dose?
    @State private var isChoosing = false
    @State private var showsAll = false
    @State private var saveFailed = false

    private var isHere: Bool { pet.archived == nil }
    private var isStraight: Bool { textSize.isAccessibilitySize || !isHere }

    var body: some View {
        let doses = app.records.doses(of: item.id), entry = app.list.entries.first { $0.item.id == item.id }
        // The older one first, because the path leads on from it.
        let shown = Array(doses.prefix(2).reversed())
        VStack(alignment: .leading, spacing: Space.s4) {
            HStack {
                Text(verbatim: item.title).font(.cardTitle).accessibilityAddTraits(.isHeader).frame(maxWidth: .infinity, alignment: .leading)
                if let entry { ItemMenu(entry: entry, newest: doses.first, edit: edit) }
            }
            Album(isStraight: isStraight) {
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, dose in sticker(dose, turn: isStraight ? 0 : index == 0 ? -4 : 4) }
                if let entry { NextPlace(entry: entry) } else { Color.clear.frame(height: 0) }
            }
            .background { if !isStraight { AlbumPath(stickers: shown.count) } }
            AdderNote(state: adder.state)
            if doses.count > 2 {
                if showsAll { older(Array(doses.dropFirst(2))) } else {
                    Button { showsAll = true } label: { doses.count == 3 ? Text("Show 1 older") : Text("Show \(doses.count - 2) older") }.buttonStyle(.chip())
                }
            }
        }
        .padding(.top, Space.s4)
        .alert("Could not save. Nothing was changed.", isPresented: $saveFailed) {}
    }

    // MARK: Stickers

    private func sticker(_ dose: Dose, turn: Double) -> some View {
        AlbumSticker(title: Text(verbatim: item.title), symbol: item.symbol, color: isHere ? pet.tint.color : .ready(.petSand), day: Text(verbatim: dose.given.short),
                     details: [dose.vet.map { Text("Given by \($0)") }, dose.smallPrint.productText, dose.smallPrint.batchWords].compactMap(\.self), turn: turn, hasPhoto: isHere || dose.photo != nil, open: isHere ? { edit(dose) } : nil) { photo(of: dose) }
    }

    @ViewBuilder private func photo(of dose: Dose) -> some View {
        Group {
            if let photo = dose.photo {
                NavigationLink(value: OpenPhoto(photo: photo, dose: dose.id)) { SmallPage(id: photo).frame(width: 44, height: 44) }
                    .accessibilityLabel(Text("Photo of the dose of \(dose.given.long)"))
            } else if isHere {
                Button { choose(for: dose) } label: { Image(systemName: "photo.badge.plus").foregroundStyle(Color.stamp).dynamicTypeSize(...DynamicTypeSize.accessibility1).frame(width: 44, height: 44).contentShape(.rect) }
                    .accessibilityLabel(Text("Add a photo to the dose of \(dose.given.long)"))
                    .modifier(choice(for: dose))
            }
        }
        .buttonStyle(.plain)
    }

    private func older(_ doses: [Dose]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(doses) { dose in
                DoseStep(title: Text(dose.given.long), details: details(of: dose), continues: dose.id != doses.last?.id, open: isHere ? { edit(dose) } : nil) { photo(of: dose) }
            }
        }
    }

    private func details(of dose: Dose) -> [Text] {
        [dose.vet.map { Text("Given by \($0)") } ?? Text("Given"), dose.smallPrint.productText, dose.smallPrint.batchWords].compactMap(\.self)
    }

    // MARK: Photos

    private func choose(for dose: Dose) { (self.dose, isChoosing) = (dose, true) }

    /// On the button itself, so what opens points at it.
    private func choice(for dose: Dose) -> PhotoChoice {
        PhotoChoice(isOpen: Binding { isChoosing && self.dose?.id == dose.id } set: { isChoosing = $0 }, pet: pet.id, current: nil, limit: 1, adder: adder) { if let photo = $0 { link(photo) } }
    }

    private func link(_ photo: UUID) {
        // Looked up again, because it may have changed while the photo was being added.
        guard var dose = dose.flatMap({ app.records.doses[$0.id] }) else { return }
        dose.photo = photo
        Task { do { try await app.save([.saveDose(dose)]) } catch { saveFailed = true } }
    }
}

/// What is due next, as a place in the album that is still empty.
private struct NextPlace: View {
    let entry: DueEntry
    @Environment(AppModel.self) private var app

    var body: some View {
        EmptyPlace {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Next due").font(.footnote).foregroundStyle(Color.textQuiet)
                (entry.next.map { Text(verbatim: $0.short) } ?? Text("Not entered")).font(.cardTitle)
                if entry.state != .later || entry.unanswered != nil { DueTags(entry: entry) }
            }
            .accessibilityElement(children: .combine)
            ButtonPair {
                if entry.unanswered != nil {
                    Button("Was it given?") { app.openVisit(for: entry) }.buttonStyle(.wide())
                } else {
                    // Only what is due has the filled button. Otherwise a page with five vaccines would have five of them.
                    Button("Record as given", systemImage: "checkmark.seal.fill") { app.record(entry.item, for: entry.pet) }.buttonStyle(.wide(entry.isUrgent ? .main : .second))
                    if entry.next == nil { Button("Add the next date") { app.setDate(of: entry.item, for: entry.pet) }.buttonStyle(.wide(.second)) }
                }
            }
        }
    }
}

/// Everything that is not needed every time.
private struct ItemMenu: View {
    let entry: DueEntry
    let newest: Dose?
    let edit: (Dose) -> Void
    @Environment(AppModel.self) private var app

    var body: some View {
        Menu {
            Button(entry.next == nil ? "Add the next date" : "Change the date", systemImage: "calendar") { app.setDate(of: entry.item, for: entry.pet) }
            if entry.unanswered != nil { Button("Record as given", systemImage: "checkmark.seal") { app.record(entry.item, for: entry.pet) } }
            else if entry.isBooked { Button("Change the visit", systemImage: "calendar.badge.checkmark") { app.openVisit(for: entry) } }
            else { Button("Booked for…", systemImage: "calendar.badge.checkmark") { app.pickVisitDay(for: entry.item) } }
            if let newest { Button(newest.smallPrint.isEmpty ? "Add batch number" : "Change batch or product", systemImage: "number") { edit(newest) } }
        } label: {
            Image(systemName: "ellipsis").font(.rowTitle).dynamicTypeSize(...DynamicTypeSize.xxxLarge).foregroundStyle(Color.ink).frame(width: 44, height: 44).background(Color.inkSoft, in: .circle)
                .accessibilityLabel(Text("More for \(entry.item.title)"))
        }
    }
}
