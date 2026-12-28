import DesignSystem
import Domain
import SwiftUI

/// "When was it given?"
struct GivenField: View {
    let model: AddModel
    /// Off when recording a dose, because then it was given.
    var allowsNotYet = true

    private var today: Day { model.app.today }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("When was it given?").font(.rowTitle).accessibilityAddTraits(.isHeader)
            ChipRows {
                chip("Today", isOn: isToday, .today(today))
                chip("Pick a date", isOn: isPicked, .picked(nil))
                if allowsNotYet { chip("Not given yet", isOn: model.state.dose.isNotYet, .notYet(due: nil)) }
            }
            if isPicked {
                DayPicker(day: model.state.dose.given, start: today, range: Day(1980, 1, 1)...today, zone: model.app.clock.timeZone()) { model.send(.when(.picked($0))) }
                    .id(DayPicker.Place.given)
            }
            if let given = model.state.dose.given {
                Text(given.long).font(.detail).foregroundStyle(Color.textQuiet)
            } else if isPicked {
                Text("Tap the date on the sticker.").font(.detail).foregroundStyle(Color.textQuiet)
            }
        }
    }

    private var isToday: Bool { if case .today = model.state.dose.when { true } else { false } }
    private var isPicked: Bool { if case .picked = model.state.dose.when { true } else { false } }

    private func chip(_ title: LocalizedStringKey, isOn: Bool, _ when: DoseDraft.When) -> some View {
        Button(title) { if !isOn { model.send(.when(when)) } }
            .buttonStyle(.chip(isOn: isOn))
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
