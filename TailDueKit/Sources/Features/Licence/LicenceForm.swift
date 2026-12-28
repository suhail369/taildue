import DesignSystem
import Domain
import SwiftUI

extension AppModel {
    /// The first licence of this pet, or a renewed one after the one it has.
    func renewLicence(of pet: Pet) {
        openNext { [self] in
            let draft = LicenceDraft.new(for: pet.id, records: records, today: today, now: clock.now(), newID: clock.newID)
            licence = FormModel(draft, isNew: true, app: self) { _ in draft.purpose == .add ? String(spoken: "City licence added") : String(spoken: "Renewal recorded") }
        }
    }

    func changeLicence(_ item: TrackedItem) {
        openNext { [self] in
            guard let draft = LicenceDraft.change(item, records: records, now: clock.now()) else { return }
            licence = FormModel(draft, isNew: false, app: self) {
                switch $0 {
                case .added, .saved: String(spoken: "City licence saved")
                case .deleted: String(spoken: "City licence deleted")
                case .unchanged: nil
                }
            }
        }
    }
}

/// Asks for one date, and offers one photo. Everything else that can stand on a licence is on that photo.
struct LicenceForm: View {
    @Bindable var model: FormModel<LicenceDraft>

    private var draft: LicenceDraft { model.draft }
    private var name: String { model.app.records.pets[draft.petID]?.name ?? "" }
    private var hasRunOut: Bool { draft.hasRunOut(today: model.app.today) }

    var body: some View {
        FormSheet(model: model, title: draft.purpose == .renew ? Text("Renewed licence for \(name)") : Text("City licence for \(name)"), action: action, delete: "Delete this licence", opened: hasRunOut ? PassedNote.place : nil) {
            date
            photo
        }
    }

    private var action: Text {
        draft.ends == nil ? Text("Choose the date first") : draft.photo.isAdding ? Text("Adding the photo") : hasRunOut ? Text("Save anyway") : Text("Save licence")
    }

    private var date: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("When does it run out?").font(.rowTitle).accessibilityAddTraits(.isHeader)
                if let before = draft.before { quiet(Text("The licence before it: until \(before.long).")) }
            }
            let first = draft.earliest, today = model.app.today
            DayPicker(day: draft.ends, start: max(first ?? today, today), range: (first ?? Day(1980, 1, 1))...Day(2100, 1, 1), zone: model.app.clock.timeZone()) { model.draft.ends = $0 }
            if let ends = draft.ends, hasRunOut {
                WarningNote(Text("\(ends.long) has already passed. The licence will be shown as run out until you record a renewal.")).id(PassedNote.place)
            } else {
                quiet(draft.ends.map { Text("\($0.long). Check it against the licence.") } ?? Text("Tap the date that stands on the licence. To get to another year, tap the name of the month."))
            }
        }
    }

    private var photo: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Photo of the licence").font(.rowTitle).accessibilityAddTraits(.isHeader)
            if let photo = draft.photo.photo {
                SmallPage(id: photo).frame(width: 120, height: 160)
                    .opacity(draft.photo.isAdding ? 0.4 : 1)
                    .overlay { if draft.photo.isAdding { ProgressView() } }
                    .accessibilityElement()
                    .accessibilityLabel(Text("Photo of the licence"))
            } else if draft.photo.isAdding { ProgressView() }
            PhotoButtons(draft: draft.photo, use: .booklet) { model.draft.photo.handle($0) }
            quiet(Text("It may show your address, so it stays off the vaccination card unless you switch it on."))
        }
    }

    private func quiet(_ text: Text) -> some View { text.font(.detail).foregroundStyle(Color.textQuiet) }
}
