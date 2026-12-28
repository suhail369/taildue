import SwiftUI

/// Says that something was saved or removed, and takes it back.
public struct ToastBar: View {
    let text: Text
    let undo: () -> Void

    public init(_ text: Text, undo: @escaping () -> Void) { (self.text, self.undo) = (text, undo) }

    public var body: some View {
        HStack(spacing: Space.s3) {
            text.font(.detail.weight(.medium)).frame(maxWidth: .infinity, alignment: .leading)
            Button(action: undo) { Text("Undo").font(.rowTitle).foregroundStyle(Color.toastAction).frame(minWidth: Space.target, minHeight: Space.target).contentShape(.rect) }
                .buttonStyle(.plain)
        }
        .foregroundStyle(Color.onToast)
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
        .padding(.vertical, Space.s1)
        .background(Color.toast, in: .rect(cornerRadius: Radius.md))
        .frame(maxWidth: 600)
        .padding(.horizontal, Space.s5)
        .padding(.bottom, Space.s2)
        // The bar keeps its shape. With very large text the words take more lines instead.
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .accessibilityElement(children: .contain)
    }
}
