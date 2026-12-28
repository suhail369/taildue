import DesignSystem
import Domain
import SwiftUI

/// A weight and its day, and nothing else.
struct WeightSheet: View {
    let model: WeightModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                switch model.state.step {
                case .form: WeightForm(model: model)
                case .checking(let grams, let before): WeightCheck(model: model, grams: grams, before: before)
                }
            }
            .background(Color.ground)
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        // A swipe should not throw away what was typed.
        .interactiveDismissDisabled(model.state.isChanged)
        .onChange(of: model.isDone) { dismiss() }
    }
}

private struct WeightForm: View {
    let model: WeightModel
    @State private var text: String
    @FocusState private var isTyping: Bool

    init(model: WeightModel) {
        self.model = model
        _text = State(initialValue: model.state.text)
    }

    private var state: WeightMachine.State { model.state }
    private var today: Day { model.app.today }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                (state.old == nil ? Text("Add a weight") : Text("Change the weight")).font(.question).accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: Space.s2) {
                    NumberField(state.unit.fieldLabel, text: $text, unit: state.unit.symbol, isFocused: $isTyping)
                    if let before = model.before {
                        Text("Before this: \(state.unit.text(before.grams)) on \(before.day.long(from: today))").font(.detail).foregroundStyle(Color.textQuiet)
                    }
                }
                days
                if state.old != nil { Button("Delete this weight") { model.send(.delete) }.buttonStyle(.wide(.quiet)).disabled(model.isSaving) }
            }
            .page()
        }
        .scrollDismissesKeyboard(.interactively)
        .bottomBar {
            WeightFailed(model: model)
            Button(state.grams == nil ? "Type the weight first" : "Save weight") { model.send(.save) }.buttonStyle(.wide()).disabled(state.grams == nil || model.isSaving)
        }
        // The rules decide what stays in the field, so a letter or a second point disappears again.
        .onChange(of: text) { _, new in
            model.send(.type(new))
            if text != state.text { text = state.text }
        }
        .onAppear { isTyping = true }
    }

    private var days: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("When was it weighed?").font(.rowTitle).accessibilityAddTraits(.isHeader)
            ChipRows {
                chip("Today", isOn: !state.isPickingDay && state.day == today) { model.send(.day(today)) }
                chip("Yesterday", isOn: !state.isPickingDay && state.day == today.adding(days: -1)) { model.send(.day(today.adding(days: -1))) }
                chip("Pick a date", isOn: isPicked) {
                    // The keyboard would cover the calendar.
                    isTyping = false
                    model.send(.openCalendar)
                }
            }
            // Above the calendar, because another month can be showing than the one that was picked.
            Text(verbatim: state.day.long).font(.detail).foregroundStyle(Color.textQuiet)
            if state.isPickingDay {
                DayPicker(day: state.day, start: state.day, range: Day(1980, 1, 1)...today, zone: model.app.clock.timeZone()) { model.send(.picked($0)) }
            }
        }
    }

    /// Also for an older weight that is being changed.
    private var isPicked: Bool { state.isPickingDay || state.day < today.adding(days: -1) }

    private func chip(_ title: LocalizedStringKey, isOn: Bool, choose: @escaping () -> Void) -> some View {
        Button(title, action: choose).buttonStyle(.chip(isOn: isOn)).accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Asked before saving, because one missing point turns 4.2 kg into 42 kg. It never guesses the right number.
private struct WeightCheck: View {
    let model: WeightModel
    let grams: Int
    let before: Weight

    var body: some View {
        let unit = model.state.unit, weight = unit.text(grams)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Is \(weight) right?").font(.question).accessibilityAddTraits(.isHeader)
                    Text("The weight before was \(unit.text(before.grams)), on \(before.day.long(from: model.app.today)).").foregroundStyle(Color.textQuiet)
                }
                VStack(spacing: Space.s2) {
                    WeightFailed(model: model)
                    Button("Change it") { model.send(.change) }.buttonStyle(.wide())
                    Button("Yes, save \(weight)") { model.send(.keep) }.buttonStyle(.wide(.second))
                }
                .disabled(model.isSaving)
            }
            .page()
        }
    }
}

private struct WeightFailed: View {
    let model: WeightModel
    var body: some View { if model.state.work == .failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) } }
}
