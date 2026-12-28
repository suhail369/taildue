import DesignSystem
import Domain
import SwiftUI

/// Dog and cat are one tap. Every other animal is behind "Other".
struct AnimalField: View {
    @Binding var kind: Pet.Kind?
    @State private var isChoosing = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Kind of animal").font(.rowTitle).accessibilityAddTraits(.isHeader)
            ChipRows {
                chip(.dog, name: Pet.Kind.dog.name, isOn: kind == .dog) { kind = .dog }
                chip(.cat, name: Pet.Kind.cat.name, isOn: kind == .cat) { kind = .cat }
                // Once chosen, the animal takes the place of "Other", and a tap opens the list again.
                chip(another ?? .other, name: another?.name ?? "Other", isOn: another != nil) { isChoosing = true }
                    .accessibilityHint(Text("Opens a list of animals"))
            }
        }
        .sheet(isPresented: $isChoosing) { AnimalSheet(kind: $kind).tint(.ink).foregroundStyle(Color.text) }
    }

    private var another: Pet.Kind? { kind == .dog || kind == .cat ? nil : kind }

    private func chip(_ kind: Pet.Kind, name: LocalizedStringKey, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                AnimalIcon(kind: kind).font(.title3)
                Text(name)
            }
        }
        .buttonStyle(.chip(isOn: isOn))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct AnimalIcon: View {
    let kind: Pet.Kind

    var body: some View {
        Group { if kind == .other { Image(systemName: "pawprint.fill") } else { Text(verbatim: kind.emoji) } }.accessibilityHidden(true)
    }
}

private struct AnimalSheet: View {
    @Binding var kind: Pet.Kind?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                TileGrid(narrowest: 100) {
                    ForEach(Pet.Kind.lessCommon, id: \.self) { choice in
                        Button { kind = choice; dismiss() } label: {
                            VStack(spacing: Space.s1) {
                                AnimalIcon(kind: choice).font(.largeTitle)
                                Text(choice.name)
                            }
                            .padding(.vertical, Space.s2)
                        }
                        .buttonStyle(.tile(isOn: kind == choice))
                        .accessibilityAddTraits(kind == choice ? .isSelected : [])
                    }
                }
                .page()
            }
            .background(Color.ground)
            .navigationTitle("Which animal?")
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
