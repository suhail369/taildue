import DesignSystem
import Domain
import SwiftUI

/// "When was it given?"
struct GivenField: View {
    var question = Text("When was it given?")
    var hint = Text("Tap the date on the sticker.")
    let when: DoseDraft.When?
    /// Off when recording a dose, because then it was given.
    var allowsNotYet = true
    let choose: (DoseDraft.When) -> Void
    @Environment(AppModel.self) private var app

    private var today: Day { app.today }
    private var dose: DoseDraft { DoseDraft(when: when) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            question.font(.rowTitle).accessibilityAddTraits(.isHeader)
            if allowsNotYet {
                ChipRows { days; chip("Not given yet", isOn: dose.isNotYet, .notYet(due: nil)) }
            } else { ButtonPair { days } }
            if isPicked {
                DayPicker(day: dose.given, start: today, range: Day(1980, 1, 1)...today, zone: app.clock.timeZone()) { choose(.picked($0)) }
                    .id(DayPicker.Place.given)
            }
            if let given = dose.given {
                Text(given.long).font(.detail).foregroundStyle(Color.textQuiet)
            } else if isPicked {
                hint.font(.detail).foregroundStyle(Color.textQuiet)
            }
        }
    }

    private var isToday: Bool { if case .today = when { true } else { false } }
    private var isPicked: Bool { if case .picked = when { true } else { false } }

    @ViewBuilder private var days: some View {
        chip("Today", isOn: isToday, .today(today))
        chip("Pick a date", isOn: isPicked, .picked(nil))
    }

    private func chip(_ title: LocalizedStringKey, isOn: Bool, _ answer: DoseDraft.When) -> some View {
        Button(title) { if !isOn { choose(answer) } }
            .buttonStyle(.chip(isOn: isOn, isWide: !allowsNotYet))
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
