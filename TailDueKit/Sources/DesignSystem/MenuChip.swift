import SwiftUI

/// Opens a list to choose from, and shows what is chosen. Before anything is chosen it shows its title.
public struct MenuChip<Choices: View>: View {
    let title: LocalizedStringKey
    let chosen: String?
    let choices: Choices

    public init(_ title: LocalizedStringKey, chosen: String?, @ViewBuilder choices: () -> Choices) { (self.title, self.chosen, self.choices) = (title, chosen, choices()) }

    public var body: some View {
        Menu { choices } label: {
            HStack(spacing: Space.s2) {
                if let chosen { Text(verbatim: chosen) } else { Text(title) }
                Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
            }
        }
        .buttonStyle(.chip())
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: chosen ?? ""))
    }
}
