import DesignSystem
import Domain
import SwiftUI

extension DueEntry {
    /// The day of the visit is still to come, or is today.
    var isBooked: Bool { if case .booked = state { true } else { false } }
    var isVisitToday: Bool { if case .booked(_, 0) = state { true } else { false } }
}

/// The state, and the open question after a visit.
struct DueTags: View {
    let entry: DueEntry

    var body: some View {
        if entry.state != .later && (entry.state != .noDate || entry.unanswered == nil) { entry.tag }
        if let day = entry.unanswered { StatusTag(Text("Was it given on \(day.visit)?"), icon: "questionmark.circle", tone: .booked) }
    }
}

/// Something due, with its next step. The first one in the list has only the two most useful buttons.
struct DueCard: View {
    let entry: DueEntry
    /// On its own sheet, where there is room for everything that can be done.
    var model: BookingModel?
    /// Its pet stands behind it in the park, so its picture is not needed again.
    var isHeld = false
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var vetForm: VetModel?
    @State private var isAddressRefused = false

    private var vet: Vet? { app.records.usualVet(of: entry.pet) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if model == nil {
                Button { app.openVisit(for: entry) } label: { heading.contentShape(.rect) }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Shows what you can do"))
            } else { heading }
            if model == nil { ButtonPair { buttons } } else { VStack(spacing: Space.s2) { buttons } }
        }
        .card()
        .held(by: isHeld ? entry.pet : nil)
        .vetSheet($vetForm)
        .alert("This address did not open in Maps", isPresented: $isAddressRefused) {} message: { Text(verbatim: vet?.addresses.first ?? "") }
    }

    private var heading: some View {
        HStack(spacing: Space.s2) {
            if isHeld { VStack(alignment: .leading, spacing: Space.s1) { facts }.fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading) }
            else { Labelled(badge: PetFace(entry.pet)) { facts } }
            if model == nil, !textSize.isAccessibilitySize { Image(systemName: "chevron.forward").font(.detail.weight(.semibold)).foregroundStyle(Color.textQuiet).accessibilityHidden(true) }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var facts: some View {
        Text(verbatim: entry.item.title).font(isHeld ? .question : .cardTitle)
        entry.about.font(.detail).foregroundStyle(Color.textQuiet)
        DueTags(entry: entry)
        if model != nil, !entry.item.isLicence, let vet { Label(vet.place.map { "\(vet.title), \($0)" } ?? vet.title, systemImage: "stethoscope").font(.detail).padding(.top, Space.s1) }
    }

    // MARK: Buttons

    @ViewBuilder private var buttons: some View {
        if entry.item.isLicence {
            Button("Record renewal") { open { app.renewLicence(of: entry.pet) } }.buttonStyle(.wide())
            if model != nil { Button("Change the licence") { open { app.changeLicence(entry.item) } }.buttonStyle(.wide(.second)) }
        } else if entry.unanswered != nil {
            Button("Yes, record it") { record() }.buttonStyle(.wide())
            Button("No, not given") { model.map { $0.send(.notBooked(entry.id)) } ?? app.notGiven(entry) }.buttonStyle(.wide(.second))
        } else if entry.isBooked {
            if entry.isVisitToday, let address = vet?.addresses.first {
                Button("Directions", systemImage: "arrow.triangle.turn.up.right.diamond") { Task { isAddressRefused = !(await PhoneApps.directions(to: address)) } }.buttonStyle(.wide())
            }
            Button("Record as given") { record() }.buttonStyle(.wide(.second))
        } else {
            booking
            Button("Record as given") { record() }.buttonStyle(.wide(.second))
        }
        if let model, !entry.item.isLicence { more(model) }
    }

    @ViewBuilder private var booking: some View {
        if let vet, vet.call != nil {
            Button("Call to book", systemImage: "phone.fill") { model.map { $0.send(.call([entry.id])) } ?? app.callToBook(entry) }
                .buttonStyle(.wide())
                .accessibilityLabel(Text("Call \(vet.title) to book"))
        } else if let vet {
            Button("Add a number for \(vet.title)") { vetForm = VetModel(VetMachine.change(vet, records: app.records), app: app) }.buttonStyle(.wide())
        } else {
            Button(app.records.vets.isEmpty ? "Add your vet" : "Choose the usual vet") { vetForm = VetModel(VetMachine.new(id: app.clock.newID(), for: entry.pet), app: app) }.buttonStyle(.wide())
        }
    }

    @ViewBuilder private func more(_ model: BookingModel) -> some View {
        if entry.isBooked {
            Button("Change the day") { model.send(.pickDay(entry.id)) }.buttonStyle(.wide(.second))
            Button("Not booked any more") { model.send(.notBooked(entry.id)) }.buttonStyle(.wide(.second))
        } else {
            // Many owners book in a chat or at the desk.
            Button(entry.unanswered == nil ? "Booked for…" : "Booked for another day…") { model.send(.pickDay(entry.id)) }.buttonStyle(.wide(.second))
        }
    }

    /// The form waits until the sheet this card is on has closed.
    private func open(_ form: () -> Void) {
        form()
        app.booking = nil
    }

    private func record() { model.map { $0.send(.record(entry.id)) } ?? app.record(entry) }
}
