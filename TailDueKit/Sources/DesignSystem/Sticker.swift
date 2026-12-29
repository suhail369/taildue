import SwiftUI

/// Something written on the sticker, or the dotted line where it will be written.
public enum StickerText {
    case none
    case blank
    case filled(Text)
}

public enum StickerMark {
    /// Recorded: the stamp.
    case given(Text)
    /// Being filled in: the outline where the stamp will land.
    case toStamp(Text?)
    case notYet
}

extension View {
    /// Paper with a dark outline and a white cut edge. It looks the same in dark mode, and so does the colour of the pet on it.
    public func stickerPaper() -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.md)
        return background(Color.paper)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Color.onPaper, lineWidth: 2) }
            .padding(5)
            .background(Color.paper, in: .rect(cornerRadius: Radius.md + 5))
            .environment(\.colorScheme, .light)
            .stuck(0)
    }
}

/// A dose looks like the label a vet pastes into the booklet: a coloured strip with the pet, and paper below.
/// It fills in while the owner answers, and recording it stamps it.
public struct DoseSticker<Lead: View>: View {
    let title: StickerText
    let detail: Text
    let symbol: String?
    let color: PetColor
    let dueTitle: Text
    let nextDue: StickerText
    let stampTitle: Text
    let mark: StickerMark
    let batch: StickerText
    let lands: Bool
    let turn: Double
    let lead: Lead
    @Environment(\.dynamicTypeSize) private var textSize

    public init(title: StickerText, detail: Text, symbol: String? = nil, color: PetColor, dueTitle: Text = Text("Next due"), nextDue: StickerText, stampTitle: Text = Text("Given"), mark: StickerMark, batch: StickerText = .none, lands: Bool = false, turn: Double = 0, @ViewBuilder lead: () -> Lead) {
        (self.title, self.detail, self.symbol, self.color) = (title, detail, symbol, color)
        (self.dueTitle, self.nextDue, self.stampTitle, self.mark, self.batch, self.lands, self.turn, self.lead) = (dueTitle, nextDue, stampTitle, mark, batch, lands, turn, lead())
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            strip
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center) { facts; Spacer(minLength: Space.s3); stamp }
                // The tilted stamp needs some room at its corners.
                VStack(alignment: .leading, spacing: Space.s6) { facts; stamp.padding(.bottom, Space.s3) }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Space.s4)
            .overlay(alignment: .top) { Color.onPaper.frame(height: 2) }
        }
        .stickerPaper()
        // A very large one would stick out at the corners.
        .rotationEffect(.degrees(textSize.isAccessibilitySize ? 0 : turn))
        .accessibilityElement(children: .combine)
    }

    private var strip: some View {
        // Beside the badge, a very large name would be broken into syllables.
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s3))
        return layout {
            lead
            VStack(alignment: .leading, spacing: 0) {
                written(title, font: .cardTitle, line: color.text)
                detail.font(.detail)
            }
            if !textSize.isAccessibilitySize {
                Spacer(minLength: 0)
                if let symbol { Image(systemName: symbol).font(.largeTitle).opacity(0.35).accessibilityHidden(true) }
            }
        }
        .foregroundStyle(color.text)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        // A plain fill would take over the round corners of the paper, also at the lower edge of the strip.
        .background(color.fill, in: .rect)
    }

    @ViewBuilder private var facts: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if case .none = nextDue {} else { fact(dueTitle, nextDue) }
            if case .none = batch {} else { fact(Text("Batch"), batch) }
        }
    }

    private func fact(_ title: Text, _ value: StickerText) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            title.font(.footnote).foregroundStyle(Color.onPaperQuiet)
            written(value, font: .figure, line: .onPaperQuiet).foregroundStyle(Color.onPaper)
        }
    }

    @ViewBuilder private func written(_ text: StickerText, font: Font, line: Color) -> some View {
        switch text {
        case .none: EmptyView()
        case .filled(let text): text.font(font)
        case .blank:
            Text(verbatim: " ").font(font).frame(width: 120)
                .overlay(alignment: .bottom) { WritingLine().stroke(line.opacity(0.7), style: .init(lineWidth: 2, lineCap: .round, dash: [0.5, 5])).frame(height: 2).padding(.bottom, Space.s1) }
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var stamp: some View {
        switch mark {
        case .given(let day): Stamp(title: stampTitle, day: day, lands: lands)
        case .toStamp(let day):
            StampFace(title: stampTitle, day: day).foregroundStyle(Color.onPaperQuiet)
                .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.onPaperQuiet, style: .init(lineWidth: 1.5, dash: [5, 4])) }
                .rotationEffect(.degrees(-7))
        case .notYet:
            Text("Not given yet").font(.tag).foregroundStyle(Color.onPaperQuiet)
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.onPaperQuiet, style: .init(lineWidth: 1.5, dash: [5, 4])) }
        }
    }
}

private struct StampFace: View {
    let title: Text
    let day: Text?
    var isSmall = false

    var body: some View {
        VStack(spacing: 0) {
            title.font(isSmall ? .rowTitle : .cardTitle)
            (day ?? Text(verbatim: "· · · · · ·")).font(isSmall ? .system(.caption, design: .rounded, weight: .bold) : .tag)
        }
        .padding(.horizontal, isSmall ? 10 : Space.s4)
        .padding(.vertical, isSmall ? Space.s1 : Space.s2)
    }
}

struct Stamp: View {
    let title: Text
    let day: Text
    let lands: Bool
    var isSmall = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var isDown = false

    var body: some View {
        StampFace(title: title, day: day, isSmall: isSmall)
            .foregroundStyle(Color.stamp)
            .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.stamp, lineWidth: isSmall ? 2 : 2.5) }
            // A wide stamp moves further at its ends.
            .rotationEffect(.degrees(textSize.isAccessibilitySize ? -3 : -7))
            // One that does not land is simply there, also in the first moment.
            .scaleEffect(isDown || !lands || reduceMotion ? 1 : 1.6)
            .opacity(isDown || !lands ? 1 : 0)
            .sensoryFeedback(.impact(weight: .heavy), trigger: isDown) { _, now in now && lands }
            .task {
                guard !isDown else { return }
                withAnimation(!lands ? nil : reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.36, bounce: 0.3)) { isDown = true }
            }
    }
}

nonisolated private struct WritingLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}
