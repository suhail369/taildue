import SwiftUI

/// A text field whose label stays visible while typing.
public struct LabelledField: View {
    public enum Kind { case line, name, phone, email, long }
    let label: LocalizedStringKey
    let kind: Kind
    let hint: Text?
    @Binding var text: String

    public init(_ label: LocalizedStringKey, text: Binding<String>, kind: Kind = .line, hint: Text? = nil) {
        (self.label, self.kind, self.hint) = (label, kind, hint)
        _text = text
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(label).font(.rowTitle).foregroundStyle(Color.text).accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text(verbatim: ""), axis: kind == .long ? .vertical : .horizontal)
                .font(.body)
                .lineLimit(kind == .long ? 1...6 : 1...1)
                .padding(Space.s4)
                .background(Color.panel, in: .rect(cornerRadius: Radius.md))
                .overlay { RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Color.lineStrong) }
                .accessibilityLabel(Text(label))
                .accessibilityHint(hint ?? Text(verbatim: ""))
                .autocorrectionDisabled()
                .submitLabel(.done)
                .keyboard(for: kind)
            hint?.font(.detail).foregroundStyle(Color.textQuiet).accessibilityHidden(true)
        }
    }
}

private extension View {
    @ViewBuilder func keyboard(for kind: LabelledField.Kind) -> some View {
        #if os(iOS)
        switch kind {
        case .line, .long: self
        case .name: textInputAutocapitalization(.words)
        case .phone: keyboardType(.phonePad)
        case .email: keyboardType(.emailAddress).textInputAutocapitalization(.never)
        }
        #else
        self
        #endif
    }
}
