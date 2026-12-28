import DesignSystem
import Domain
import SwiftUI

/// Whether a pet's weight is changing: the time shown, the graph, and every weight in it.
struct WeightView: View {
    let id: UUID
    @Environment(AppModel.self) private var app
    /// Nil until the owner chooses one. Then the graph opens on the shortest time that has two weights in it.
    @State private var span: WeightSpan?
    /// The weight that was tapped on the graph.
    @State private var chosen: UUID?
    @State private var form: WeightModel?

    var body: some View {
        if let pet = app.records.pets[id] {
            ScrollView { content(pet, app.records.weights(of: id)).page() }
                .background(Color.ground)
                .inlineTitle()
                .toastAboveBar()
                .bottomBar { if pet.archived == nil { Button("Add a weight", systemImage: "plus") { add(to: pet) }.buttonStyle(.wide()) } }
                .sheet(item: $form) { WeightSheet(model: $0).holdsTheScreen().tint(.ink).foregroundStyle(Color.text) }
        }
    }

    private func content(_ pet: Pet, _ all: [Weight]) -> some View {
        let span = span ?? .shortest(for: all, today: app.today), shown = span.weights(in: all, today: app.today)
        // An archived pet's weights can be looked at, not changed.
        let edit = pet.archived == nil ? edit : nil
        return VStack(alignment: .leading, spacing: Space.s4) {
            Labelled(badge: PetFace(pet)) {
                Text("Weight").font(.screenTitle).accessibilityAddTraits(.isHeader)
                Text(verbatim: pet.name).font(.detail).foregroundStyle(Color.textQuiet)
            }
            if all.isEmpty { empty } else {
                if all.count > 1 { spans(span) }
                WeightCard(all: all, shown: shown, span: span, chosen: $chosen, edit: edit)
                if !shown.isEmpty { WeightList(weights: shown.reversed(), edit: edit) }
                let older = all.count - shown.count
                if older > 0 {
                    Button { show(.all) } label: { older == 1 ? Text("Show 1 older") : Text("Show \(older) older") }.buttonStyle(.wide(.quiet))
                }
            }
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("No weights yet").font(.cardTitle)
            Text("Add the weight from the last vet visit, or from your own scales.").foregroundStyle(Color.textQuiet)
        }
        .card()
    }

    private func spans(_ current: WeightSpan) -> some View {
        ChipRows {
            ForEach(WeightSpan.allCases, id: \.self) { span in
                Button(span.title) { show(span) }
                    .buttonStyle(.chip(isOn: span == current))
                    .accessibilityAddTraits(span == current ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Time shown"))
    }

    private func show(_ new: WeightSpan) { (span, chosen) = (new, nil) }

    private func add(to pet: Pet) { form = WeightModel(for: pet, app: app, done: showNew) }

    private func edit(_ weight: Weight) { form = WeightModel(changing: weight, app: app, done: showNew) }

    /// An old page typed in afterwards can lie before the time shown. The owner has to see where it landed.
    private func showNew(_ outcome: WeightMachine.Outcome) {
        chosen = nil
        guard case .saved(let weight) = outcome, let now = span else { return }
        let all = app.records.weights(of: id)
        if !now.weights(in: all, today: app.today).contains(weight) { span = .shortest(for: all, today: app.today, showing: weight.id) }
    }
}

/// Every weight in the time shown, newest first. It says the same as the graph, so nothing depends on seeing the line.
private struct WeightList: View {
    let weights: [Weight]
    let edit: ((Weight) -> Void)?
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(weights) { weight in
                if weight.id != weights.first?.id { Divider().overlay(Color.line) }
                if let edit {
                    Button { edit(weight) } label: { row(weight, isButton: true) }.buttonStyle(.plain).accessibilityHint(Text("Opens it to change or delete it"))
                } else {
                    row(weight, isButton: false).accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s1)
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.line) }
        .background(Color.surface, in: .rect(cornerRadius: Radius.lg))
    }

    private func row(_ weight: Weight, isButton: Bool) -> some View {
        Beside {
            Text(verbatim: weight.day.long).frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: WeightUnit.ofThisPhone.text(weight.grams)).font(.figure)
            if isButton, !textSize.isAccessibilitySize { Image(systemName: "chevron.forward").font(.detail.weight(.semibold)).foregroundStyle(Color.textQuiet).accessibilityHidden(true) }
        }
        .padding(.vertical, Space.s2)
        .frame(minHeight: 52)
        .contentShape(.rect)
    }
}
