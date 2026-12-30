import DesignSystem
import Domain
import SwiftUI

/// The owner moves the page and pulls at the corners until only the sticker is in the frame, and says whose sticker it is.
struct StickerFrame: View {
    let page: OpenPage
    let cutter: StickerCutter
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var cut: StickerCut

    init(page: OpenPage, cutter: StickerCutter) {
        (self.page, self.cutter) = (page, cutter)
        _cut = State(initialValue: page.cut)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                FramedPhoto(page.image, shown: shown, closest: cut.closest, smallest: CGSize(width: cut.shortest.wide / cut.width, height: cut.shortest.high / cut.height)) { place in
                    cut.show(x: place.minX * cut.width, y: place.minY * cut.height, wide: place.width * cut.width, high: place.height * cut.height)
                }
                .allowsHitTesting(!cutter.state.isBusy)
                .accessibilityElement()
                .accessibilityLabel(Text("The part of the photo that is shown"))
                .accessibilityActions {
                    Button("Show more of the top") { cut.move(down: -0.2) }
                    Button("Show more of the bottom") { cut.move(down: 0.2) }
                    Button("Show more of the left") { cut.move(right: -0.2) }
                    Button("Show more of the right") { cut.move(right: 0.2) }
                    Button("Make the frame wider") { cut.stretch(wide: 1.25) }
                    Button("Make the frame narrower") { cut.stretch(wide: 0.8) }
                    Button("Make the frame taller") { cut.stretch(high: 1.25) }
                    Button("Make the frame lower") { cut.stretch(high: 0.8) }
                }
                // Below this there is no room to pull at a corner. On a small phone with large text the rest scrolls instead.
                .frame(minHeight: 240)
                bar.layoutPriority(1)
            }
            .deepScreen()
            .pageTitle("Cut out a sticker")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .tint(.onDeep)
    }

    private var shown: CGRect {
        CGRect(x: cut.x / cut.width, y: cut.y / cut.height, width: cut.wide / cut.width, height: cut.high / cut.height)
    }

    private var bar: some View {
        VStack(spacing: Space.s4) {
            ViewThatFits(in: .vertical) {
                controls
                ScrollView { controls }
            }
            if cutter.state.hasFailed {
                Text("Could not save. Nothing was changed.").font(.detail.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
            }
            Button("Keep this sticker") { cutter.cut(cut, app: app) }.buttonStyle(.wide(.onDeep)).disabled(cutter.state.isBusy)
        }
        // The page is deep in light too, and the track of the slider has to show on it.
        .environment(\.colorScheme, .dark)
        // Any larger, and the photo has no room.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .frame(maxWidth: 600)
        .padding(.horizontal, Space.s5)
        .padding(.vertical, Space.s4)
        .frame(maxWidth: .infinity)
        .background(Color.inkDeep)
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text("Move the photo and pull at the corners until only the sticker is in the frame.").font(.detail)
            if cut.closest > 1 {
                Slider(value: Binding(get: { cut.zoom }, set: { cut.zoom(to: $0) }), in: 1...cut.closest) { Text("Zoom") } minimumValueLabel: {
                    Image(systemName: "minus.magnifyingglass").accessibilityHidden(true)
                } maximumValueLabel: {
                    Image(systemName: "plus.magnifyingglass").accessibilityHidden(true)
                }
            }
            whose
        }
    }

    /// Without any dose there is nothing to ask. The sticker is then a new photo from which a dose can be added.
    @ViewBuilder private var whose: some View {
        let doses = app.records.stickerDoses(on: page.page)
        if !doses.isEmpty {
            Beside {
                Text("Which dose is it?").font(.rowTitle).frame(minWidth: 96, maxWidth: .infinity, alignment: .leading).accessibilityHidden(true)
                MenuChip("Which dose is it?", chosen: cutter.state.dose.flatMap { app.records.doses[$0] }.map(words) ?? String(spoken: "No dose yet")) {
                    Picker("Which dose is it?", selection: Binding { cutter.state.dose } set: { cutter.send(.chose(dose: $0), app) }) {
                        Text("No dose yet").tag(UUID?.none)
                        ForEach(doses) { Text(verbatim: words(for: $0)).tag(UUID?.some($0.id)) }
                    }
                }
                // A long name takes the room it needs, and the question goes on in a second line.
                .layoutPriority(1)
            }
        }
    }

    private func words(for dose: Dose) -> String { String(spoken: "\(app.records.items[dose.itemID]?.title ?? ""), \(dose.given.short)") }
}
