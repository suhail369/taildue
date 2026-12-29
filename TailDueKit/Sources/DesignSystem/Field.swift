import SwiftUI

/// A text field whose label stays visible while typing.
public struct LabelledField: View {
    public enum Kind: Equatable {
        case line, name, phone, email, long
        /// Something in the middle of a sentence, so it does not start with a capital.
        case word
        /// A number that can have letters in it.
        case code
        /// The owner's own words. At least this many lines are in view, and all of a longer text.
        case text(lines: Int)

        var isLong: Bool { if case .text = self { true } else { self == .long } }
        var isText: Bool { if case .text = self { true } else { false } }
        var lines: ClosedRange<Int> { if case .text(let lines) = self { lines...1000 } else { self == .long ? 1...6 : 1...1 } }
    }

    let label: LocalizedStringKey
    let kind: Kind
    let hint: Text?
    let focus: FocusState<Bool>.Binding?
    let next: (() -> Void)?
    @Binding var text: String
    @FocusState private var isFocused: Bool

    /// `next` goes on to the field after this one, from the keyboard.
    public init(_ label: LocalizedStringKey, text: Binding<String>, kind: Kind = .line, hint: Text? = nil, isFocused: FocusState<Bool>.Binding? = nil, next: (() -> Void)? = nil) {
        (self.label, self.kind, self.hint, focus, self.next) = (label, kind, hint, isFocused, next)
        _text = text
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(label).font(.rowTitle).foregroundStyle(Color.text).accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text(verbatim: ""), axis: kind.isLong ? .vertical : .horizontal)
                .focused(focus ?? $isFocused)
                .font(.body)
                .lineLimit(kind.lines)
                .padding(Space.s4)
                .background(Color.panel, in: .rect(cornerRadius: Radius.md))
                .overlay { RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Color.lineStrong) }
                .accessibilityLabel(Text(label))
                .accessibilityHint(hint ?? Text(verbatim: ""))
                .autocorrectionDisabled(!kind.isText)
                .submitLabel(kind.isText ? .return : next == nil ? .done : .next)
                .onSubmit { next?() }
                .keyboard(for: kind)
            hint?.font(.detail).foregroundStyle(Color.textQuiet).accessibilityHidden(true)
        }
    }
}

private extension View {
    @ViewBuilder func keyboard(for kind: LabelledField.Kind) -> some View {
        #if os(iOS)
        switch kind {
        case .line, .long, .text: self
        case .word: textInputAutocapitalization(.never)
        case .code: keyboardType(.numbersAndPunctuation).textInputAutocapitalization(.characters)
        case .name: textInputAutocapitalization(.words)
        case .phone: keyboardType(.phonePad)
        case .email: keyboardType(.emailAddress).textInputAutocapitalization(.never)
        }
        #else
        self
        #endif
    }
}
