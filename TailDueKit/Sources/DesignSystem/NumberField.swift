import SwiftUI

/// One large number with its unit, when that is the only thing a screen asks for.
public struct NumberField: View {
    let label: Text
    let unit: Text
    @Binding var text: String
    @FocusState.Binding var isFocused: Bool

    public init(_ label: Text, text: Binding<String>, unit: Text, isFocused: FocusState<Bool>.Binding) {
        (self.label, self.unit) = (label, unit)
        _text = text
        _isFocused = isFocused
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            // The field is as wide as its number, so the unit stands right behind it.
            Text(verbatim: text.isEmpty ? "0" : text).lineLimit(1).padding(.trailing, Space.s1).hidden()
                .overlay {
                    TextField(text: $text, prompt: Text(verbatim: "0").foregroundStyle(Color.textQuiet)) { label }
                        .focused($isFocused)
                        .decimalKeyboard()
                        .accessibilityLabel(label)
                        // The field keeps room for its cursor. Without this it would shrink every number a little.
                        .padding(.trailing, -Space.s2)
                }
                .font(.screenTitle.monospacedDigit())
                // At the largest text sizes a horse's weight is wider than the screen. A digit out of sight would be a wrong weight.
                .minimumScaleFactor(0.5)
            unit.font(.cardTitle).foregroundStyle(Color.textQuiet).accessibilityHidden(true)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.panel, in: .rect(cornerRadius: Radius.md))
        .overlay { RoundedRectangle(cornerRadius: Radius.md).strokeBorder(isFocused ? Color.ink : .lineStrong, lineWidth: isFocused ? 2.5 : 1) }
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
    }
}

private extension View {
    @ViewBuilder func decimalKeyboard() -> some View {
        #if os(iOS)
        keyboardType(.decimalPad)
        #else
        self
        #endif
    }
}
