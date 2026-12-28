import DesignSystem
import Domain
import SwiftUI

/// Everything about a pet that is not a record. Only its name and animal were asked for when it was added.
struct DetailsForm: View {
    private static let chip = "chip"

    @Bindable var model: FormModel<DetailsDraft>
    @State private var opened: String?
    @FocusState private var isTypingChip: Bool

    var body: some View {
        FormSheet(model: model, title: Text("Details"), action: action, opened: opened) {
            PetFields(name: $model.draft.pet.name, kind: Binding { model.draft.pet.kind } set: { if let kind = $0 { model.draft.pet.kind = kind } }, tint: $model.draft.pet.tint, photo: model.draft.photo) {
                model.draft.photo.handle($0)
            }
            LabelledField("Breed", text: $model.draft.pet.breed, kind: .name)
            ChoiceField(question: "Sex", choices: [("Female", .female), ("Male", .male), ("Not known", nil)], chosen: model.draft.pet.sex) { model.draft.pet.sex = $0 }
            BirthField(draft: model.draft.birth) { model.draft.birth.handle($0, today: model.app.today) }
            LabelledField("Microchip number", text: $model.draft.pet.chip, kind: .code, hint: doubt?.text, isFocused: $isTypingChip).id(Self.chip)
        }
        // Both open something below what was tapped, where the button or the keyboard would hide it.
        .onChange(of: model.draft.birth.precision) { _, precision in opened = precision == .unknown ? nil : BirthField.place }
        .onChange(of: doubt != nil) { _, isDoubted in opened = isDoubted ? Self.chip : nil }
    }

    /// The first few digits are not a mistake yet.
    private var doubt: ChipNumber.Doubt? {
        let doubt = ChipNumber.doubt(about: model.draft.pet.chip)
        if isTypingChip, case .length(..<9) = doubt { return nil }
        return doubt
    }

    private var action: Text {
        let draft = model.draft.tidy
        return draft.pet.name.isEmpty ? Text("Type a name first") : draft.photo.isAdding ? Text("Adding the photo") : draft.birth.isUnfinished ? Text("Choose the birthday first") : Text("Save details")
    }
}

/// As exact as the owner can be: a day, a month, or only a year.
struct BirthField: View {
    static let place = "birthday"

    let draft: BirthDraft
    let send: (BirthDraft.Event) -> Void
    @Environment(AppModel.self) private var app

    private var today: Day { app.today }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ChoiceField(question: "Birthday", choices: [("Exact date", .exact), ("Month and year", .about), ("Not known", .unknown)], chosen: draft.precision) { send(.precision($0)) }
            switch draft.precision {
            case .exact:
                // Above the calendar, because another month can be showing than the one that was picked.
                if let day = draft.day {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        quiet(Text(verbatim: day.long))
                        age
                    }
                } else {
                    quiet(Text("Tap the day. To get to another year, tap the name of the month."))
                }
                DayPicker(day: draft.day, start: draft.start(today: today), range: Day(today.year - 100, 1, 1)...today, zone: app.clock.timeZone()) { send(.day($0)) }
            case .about:
                yearAndMonth
                age
            case .unknown: EmptyView()
            }
        }
        .id(BirthField.place)
    }

    @ViewBuilder private var age: some View {
        if let age = draft.birth?.age(on: today) { quiet(Text("Age: \(age.words)")) }
    }

    private func quiet(_ text: Text) -> some View { text.font(.detail).foregroundStyle(Color.textQuiet) }

    /// Lists, not a wheel. A wheel always shows an answer, also before the owner has given one.
    private var yearAndMonth: some View {
        ChipRows {
            list("Year", chosen: draft.year.map { Day($0, 1, 1).yearOnly }) {
                Picker("Year", selection: Binding { draft.year } set: { if let year = $0 { send(.year(year)) } }) {
                    ForEach(BirthDraft.years(today: today), id: \.self) { Text(verbatim: Day($0, 1, 1).yearOnly).tag(Int?.some($0)) }
                }
            }
            if let year = draft.year {
                list("Month, if you know it", chosen: draft.month.map { Day(year, $0, 1).wholeMonth }) {
                    Picker("Month", selection: Binding { draft.month } set: { send(.month($0)) }) {
                        Text("Not known").tag(Int?.none)
                        ForEach(draft.months(today: today), id: \.self) { Text(verbatim: Day(year, $0, 1).wholeMonth).tag(Int?.some($0)) }
                    }
                }
            }
        }
    }

    private func list(_ title: LocalizedStringKey, chosen: String?, @ViewBuilder choices: () -> some View) -> some View {
        Menu(content: choices) {
            HStack(spacing: Space.s2) {
                if let chosen { Text(verbatim: chosen) } else { Text(title) }
                Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
            }
        }
        .buttonStyle(.chip())
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: chosen ?? ""))
    }
}
