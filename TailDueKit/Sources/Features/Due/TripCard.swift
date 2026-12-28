import DesignSystem
import Domain
import SwiftUI

/// Says that pets are due close together. It gives the dates and stops there: it never proposes a day, because that could mean giving a dose late.
struct TripCard: View {
    let trip: SharedTrip
    @Environment(AppModel.self) private var app
    /// Grows with the faces, so that three of them fit on the card at every text size.
    @ScaledMetric(relativeTo: .headline) private var overlap = 10.0

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Labelled(badge: faces) {
                trip.title.font(.rowTitle).accessibilityAddTraits(.isHeader)
                trip.closeness.font(.detail).foregroundStyle(Color.textQuiet)
            }
            VStack(spacing: 0) {
                ForEach(trip.entries) { entry in
                    if entry.id != trip.entries.first?.id { Divider().overlay(Color.line) }
                    TripLine(entry: entry)
                }
            }
            VStack(spacing: Space.s2) {
                if let vet = trip.vet, vet.call != nil {
                    Button { app.callToBook(trip) } label: { Label { trip.callTitle } icon: { Image(systemName: "phone.fill") } }
                        .buttonStyle(.wide(.second))
                        .accessibilityLabel(trip.callTitle(vet))
                }
                // Many owners book in a chat or at the desk.
                Button("Booked for…") { app.pickVisitDay(for: trip) }.buttonStyle(.wide(trip.vet?.call == nil ? .second : .quiet))
            }
        }
        .card()
    }

    /// The names are below, so more than three faces would only take room.
    private var faces: some View {
        HStack(spacing: -overlap) {
            ForEach(trip.pets.prefix(3)) { pet in PetFace(pet, size: .small).padding(3).background(Color.surface, in: .circle) }
        }
    }
}

private struct TripLine: View {
    let entry: DueEntry
    @Environment(AppModel.self) private var app

    var body: some View {
        Button { app.openVisit(for: entry) } label: {
            Opening {
                Beside {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: entry.pet.name).font(.rowTitle)
                        Text(verbatim: entry.item.title).font(.detail).foregroundStyle(Color.textQuiet)
                        if isLate { entry.state.tag }
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let next = entry.next { Text(verbatim: next.dayOnly).font(.figure) }
                }
            }
            .padding(.vertical, Space.s2)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Shows what you can do"))
    }

    /// A date alone does not say that it has passed.
    private var isLate: Bool {
        switch entry.state { case .overdue, .today: true; default: false }
    }
}

private extension SharedTrip {
    var title: Text { pets.count == 2 ? Text("One trip could cover both pets") : Text("One trip could cover all \(pets.count) pets") }

    /// "Within 5 days" alone would sound like the next five days.
    var closeness: Text {
        switch days {
        case 0: Text("Due on the same day")
        case 1: Text("Due 1 day apart")
        default: entries.count == 2 ? Text("Due \(days) days apart") : Text("Due within \(days) days of each other")
        }
    }

    var callTitle: Text { pets.count == 2 ? Text("Call to book both") : Text("Call to book all \(pets.count) pets") }

    func callTitle(_ vet: Vet) -> Text { pets.count == 2 ? Text("Call \(vet.title) to book both") : Text("Call \(vet.title) to book all \(pets.count) pets") }
}
