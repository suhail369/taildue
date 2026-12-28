import SwiftUI

/// A text field whose label stays visible while typing.
public struct LabelledField: View {
    let label: LocalizedStringKey
    @Binding var text: String

    public init(_ label: LocalizedStringKey, text: Binding<String>) {
        self.label = label
        _text = text
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(label).font(.rowTitle).foregroundStyle(Color.text).accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text(verbatim: ""), axis: .vertical)
                .font(.body)
                .padding(Space.s4)
                .background(Color.panel, in: .rect(cornerRadius: Radius.md))
                .overlay { RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Color.lineStrong) }
                .accessibilityLabel(Text(label))
                .autocorrectionDisabled()
                .submitLabel(.done)
                // Names are one line. Return finishes typing instead of starting a second line.
                .onChange(of: text) { _, new in if new.contains("\n") { text = new.replacing("\n", with: ""); Keyboard.hide() } }
        }
    }
}

public enum Keyboard {
    public static func hide() {
        #if canImport(UIKit)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #endif
    }
}
