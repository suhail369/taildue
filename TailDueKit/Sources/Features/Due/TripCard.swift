import DesignSystem
import Domain
import SwiftUI

/// Says that pets are due close together. It gives the dates and stops there: it never proposes a day, because that could mean giving a dose late.
struct TripCard: View {
    let trip: SharedTrip
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s1) {
                trip.title.font(.cardTitle).accessibilityAddTraits(.isHeader)
                trip.closeness.font(.detail).foregroundStyle(Color.textQuiet)
            }
            VStack(spacing: Space.s2) { ForEach(trip.entries) { TripLine(entry: $0) } }
            ButtonPair {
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
}

private struct TripLine: View {
    let entry: DueEntry
    @Environment(AppModel.self) private var app

    var body: some View {
        Button { app.openVisit(for: entry) } label: {
            Beside {
                Labelled(badge: PetSticker(app.photos.picture(of: entry.pet), color: entry.pet.tint.color, side: 44, turn: -4)) {
                    Text(verbatim: entry.pet.name).font(.rowTitle)
                    Text(verbatim: entry.item.title).font(.detail)
                    if entry.isLate { entry.state.tag }
                }
                if let next = entry.next { CalendarLeaf(month: next.monthOnly, day: next.dayNumber).accessibilityLabel(Text(verbatim: next.dayOnly)) }
            }
            .row(entry.pet.tint.color)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Shows what you can do"))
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
