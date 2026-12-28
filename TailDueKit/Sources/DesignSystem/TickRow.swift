import SwiftUI

/// One of several things that can be chosen together. The square tick says that more than one is fine.
public struct TickRow<Label: View>: View {
    let isOn: Bool
    let toggle: () -> Void
    let label: Label
    @Environment(\.dynamicTypeSize) private var textSize

    public init(isOn: Bool, toggle: @escaping () -> Void, @ViewBuilder label: () -> Label) { (self.isOn, self.toggle, self.label) = (isOn, toggle, label()) }

    public var body: some View {
        Button(action: toggle) {
            HStack(spacing: Space.s3) {
                label.frame(maxWidth: .infinity, alignment: .leading)
                if !textSize.isAccessibilitySize { tick }
            }
            // With very large text a row is taller than the screen. The tick stays at the top, beside the picture, where it is seen.
            .overlay(alignment: .topTrailing) { if textSize.isAccessibilitySize { tick } }
            .card()
            .overlay { if isOn { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.ink, lineWidth: 2) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }

    private var tick: some View {
        Image(systemName: isOn ? "checkmark.square.fill" : "square").font(.title2).foregroundStyle(isOn ? Color.ink : .lineStrong).accessibilityHidden(true)
    }
}
