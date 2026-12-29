import DesignSystem
import Domain
import SwiftUI

/// Something further down the list, on its pet's colour.
struct DueRow: View {
    let entry: DueEntry
    @Environment(AppModel.self) private var app

    /// Nothing can be booked or recorded sensibly before the vet has said when.
    private var needsDate: Bool { entry.state == .noDate && entry.unanswered == nil && !entry.item.isLicence }

    var body: some View {
        Button { needsDate ? app.setDate(of: entry.item, for: entry.pet) : app.openVisit(for: entry) } label: {
            Beside {
                Labelled(badge: PetSticker(app.photos.picture(of: entry.pet), color: entry.pet.tint.color, turn: -4)) {
                    Text(verbatim: entry.item.title).font(.rowTitle)
                    if let wait { wait.font(.detail) } else {
                        entry.about.font(.detail)
                        if entry.state != .later || entry.unanswered != nil { DueTags(entry: entry) }
                    }
                }
                // The words already have the date, except where they say how long it still is.
                if let day { CalendarLeaf(month: day.monthOnly, day: day.dayNumber).accessibilityLabel(Text(verbatim: day.long)).accessibilityHidden(wait == nil) }
            }
            .card(entry.pet.tint.color)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(needsDate ? Text("Adds the next date") : Text("Shows what you can do"))
    }

    /// For the next days, how long it still is says more than the date, which is on the leaf.
    private var wait: Text? {
        guard entry.unanswered == nil, !entry.item.isLicence, case .soon(let days) = entry.state else { return nil }
        return days == 1 ? Text("\(entry.pet.name), tomorrow") : Text("\(entry.pet.name), in \(days) days")
    }

    /// The day something happens: that of the visit, once there is one.
    private var day: Day? { if case .booked(let visit, _) = entry.state { visit } else { entry.next } }
}
