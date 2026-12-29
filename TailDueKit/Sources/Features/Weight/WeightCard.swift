import DesignSystem
import Domain
import SwiftUI

/// The answer in one line, and below it the graph.
struct WeightCard: View {
    /// Oldest first, and never empty.
    let all: [Weight]
    let shown: [Weight]
    let span: WeightSpan
    @Binding var chosen: UUID?
    /// Nil for an archived pet.
    let edit: ((Weight) -> Void)?
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize

    private var unit: WeightUnit { app.unit }

    var body: some View {
        let picked = shown.first { $0.id == chosen }, last = all[all.count - 1]
        let graph = WeightGraph(shown, span: span, today: app.today, unit: unit)
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if graph != nil { headline(picked ?? last, detail: picked?.day.long ?? unit.change(from: shown[0], to: last, today: app.today), isPicked: picked != nil) }
                else { headline(last, detail: last.day.long, isPicked: false) }
            }
            .foregroundStyle(Color.text)
            .padding(Space.s4)
            .background(Color.tileGreen, in: .rect)
            below(graph).padding(Space.s4).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.surface)
        .clipShape(.rect(cornerRadius: Radius.lg))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.line) }
    }

    private func below(_ graph: WeightGraph?) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if let graph {
                line(graph)
                if textSize.isAccessibilitySize { Text(verbatim: inWords).font(.detail).foregroundStyle(Color.textQuiet).accessibilityHidden(true) }
                if graph.hasGap {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                        DottedLine()
                        Text("More than 6 months without a weight").font(.detail).foregroundStyle(Color.textQuiet)
                    }
                }
            } else {
                span.tooFew(shown.count).font(.detail).foregroundStyle(Color.textQuiet)
            }
        }
    }

    private func headline(_ weight: Weight, detail: String, isPicked: Bool) -> some View {
        Beside {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: unit.text(weight.grams)).font(.screenTitle)
                Text(verbatim: detail).font(.detail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            if isPicked, let edit { Button("Edit") { edit(weight) }.buttonStyle(.chip(onCard: true)) }
        }
    }

    private func line(_ graph: WeightGraph) -> some View {
        let index = graph.points.firstIndex { $0.weight.id == chosen }
        return LineGraph(
            points: graph.points.indices.map { place in
                let point = graph.points[place]
                return .init(x: point.x, y: point.y, isAfterGap: point.isAfterGap, hasDot: !graph.isDense || place == graph.points.count - 1,
                             label: graph.points.count == 2 && index == nil ? Text(verbatim: unit.text(point.weight.grams)) : nil)
            },
            chosen: index, unit: unit.symbol,
            side: graph.marks.map { .init(at: $0.y, Text(verbatim: WeightUnit.number($0.amount))) },
            below: graph.dayMarks.map { .init(at: $0.x, Text(verbatim: $0.words)) }
        ) { x in
            let tapped = graph.points[graph.point(at: x)].weight.id
            chosen = chosen == tapped ? nil : tapped
        }
        // Read aloud as one thing. Swiping up and down goes from weight to weight, and the list below holds them all.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: inWords))
        .accessibilityValue(index.map { Text(verbatim: "\(unit.text(graph.points[$0].weight.grams)), \(graph.points[$0].weight.day.long)") } ?? Text(verbatim: ""))
        .accessibilityAdjustableAction { direction in
            let next = (index ?? graph.points.count) + (direction == .increment ? 1 : -1)
            if graph.points.indices.contains(next) { chosen = graph.points[next].weight.id }
        }
    }

    private var inWords: String {
        let grams = shown.map(\.grams), first = shown[0], last = shown[shown.count - 1]
        return String(spoken: "\(shown.count) weights, from \(unit.text(first.grams)) on \(first.day.long) to \(unit.text(last.grams)) on \(last.day.long). Lowest \(unit.text(grams.min()!)), highest \(unit.text(grams.max()!)).")
    }
}

private extension WeightGraph.DayMark {
    var words: String {
        switch look {
        case .day: day.dayOnly
        case .month: day.monthOnly
        case .year: day.yearOnly
        }
    }
}
