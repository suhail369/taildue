import SwiftUI

/// One of several things that can be chosen together. The square tick says that more than one is fine.
public struct TickRow<Label: View>: View {
    let isOn: Bool
    let toggle: () -> Void
    let label: Label

    public init(isOn: Bool, toggle: @escaping () -> Void, @ViewBuilder label: () -> Label) { (self.isOn, self.toggle, self.label) = (isOn, toggle, label()) }

    public var body: some View {
        Button(action: toggle) {
            HStack(spacing: Space.s3) {
                label.frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: isOn ? "checkmark.square.fill" : "square").font(.title2).foregroundStyle(isOn ? Color.ink : .lineStrong).accessibilityHidden(true)
            }
            .card()
            .overlay { if isOn { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.ink, lineWidth: 2) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}
