import DesignSystem
import Domain
import SwiftUI

/// Only a button until the owner wants to type it, so recording a dose stays as short as it was.
struct SmallPrintField: View {
    @Binding var print: SmallPrint?
    @FocusState private var isTyping: Bool

    var body: some View {
        if print == nil {
            Button("Add batch number", systemImage: "number") { print = SmallPrint() }.buttonStyle(.chip())
        } else {
            // The keyboard opens only for somebody who just tapped the button, not for everybody who comes back to this page.
            SmallPrintFields(print: Binding { print ?? SmallPrint() } set: { print = $0 }, isFocused: $isTyping)
                .onAppear { if print == SmallPrint() { isTyping = true } }
        }
    }
}

struct SmallPrintFields: View {
    /// So a page can scroll to it.
    static let place = "small print"
    @Binding var print: SmallPrint
    let isFocused: FocusState<Bool>.Binding
    @FocusState private var isTypingProduct: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            LabelledField("Batch number", text: $print.batch, kind: .code, hint: Text("Printed on the sticker. You can leave it out."), isFocused: isFocused) { isTypingProduct = true }
            LabelledField("Product name", text: $print.product, hint: Text("The brand on the sticker, if you want to keep it too."), isFocused: $isTypingProduct)
        }
        .id(Self.place)
    }
}
