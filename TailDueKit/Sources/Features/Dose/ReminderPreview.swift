import DesignSystem
import Domain
import SwiftUI

/// The reminder as it will look on the Lock Screen, shown before the phone asks for permission.
/// The words and the picture are the ones the real reminder uses.
struct ReminderPreview: View {
    let line: PlannedReminder.Line
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let pet = line.pet, color = pet.tint.color
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3)) : AnyLayout(HStackLayout(spacing: Space.s2))
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("This is how it will look").font(.tag)
            layout {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.onInk)
                    .frame(width: 36, height: 36)
                    .background(Color.action, in: .rect(cornerRadius: Radius.sm))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: line.text(for: pet.name)).font(.detail.weight(.semibold))
                    Text(verbatim: line.advice).font(.detail)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                PetTile(app.photos.picture(kind: pet.kind, photo: pet.photo), color: color, side: 42).clipShape(.rect(cornerRadius: Radius.sm))
            }
            .padding(Space.s3)
            .foregroundStyle(Color.text)
            .background(Color.surface, in: .rect(cornerRadius: Radius.lg))
            .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
        }
        .card(color)
        .accessibilityElement(children: .combine)
    }
}

extension PlannedReminder.Line {
    /// The first reminder that comes for this date.
    static func first(for item: TrackedItem, of pet: Pet, due: Day, today: Day, _ settings: ReminderSettings) -> Self {
        let days = today.days(until: due), ahead = settings.daysAhead(for: due, today: today)
        return .init(pet: pet, item: item, due: due, reason: days <= 0 ? .overdue : ahead.map { .ahead(days: $0) } ?? (days > 1 ? .tomorrow : .today))
    }
}
