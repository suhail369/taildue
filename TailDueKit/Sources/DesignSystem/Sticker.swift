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

/// A dose looks like the label a vet pastes into the booklet: a coloured strip with the pet, a tear line, and paper below.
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
    let lead: Lead
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var stripHeight: CGFloat = 0

    public init(title: StickerText, detail: Text, symbol: String? = nil, color: PetColor, dueTitle: Text = Text("Next due"), nextDue: StickerText, stampTitle: Text = Text("Given"), mark: StickerMark, batch: StickerText = .none, lands: Bool = false, @ViewBuilder lead: () -> Lead) {
        (self.title, self.detail, self.symbol, self.color) = (title, detail, symbol, color)
        (self.dueTitle, self.nextDue, self.stampTitle, self.mark, self.batch, self.lands, self.lead) = (dueTitle, nextDue, stampTitle, mark, batch, lands, lead())
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            strip.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { stripHeight = $0 }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center) { facts; Spacer(minLength: Space.s3); stamp }
                // The tilted stamp needs some room at its corners.
                VStack(alignment: .leading, spacing: Space.s6) { facts; stamp.padding(.bottom, Space.s3) }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Space.s4)
            .overlay(alignment: .top) { TearLine().stroke(Color.onPaperQuiet.opacity(0.5), style: .init(lineWidth: 1.5, dash: [5, 5])).frame(height: 1).padding(.horizontal, Space.s4) }
        }
        .background(Color.paper)
        .clipShape(StickerShape(tear: stripHeight))
        .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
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
        .background(color.fill)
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
                .overlay(alignment: .bottom) { TearLine().stroke(line.opacity(0.7), style: .init(lineWidth: 2, lineCap: .round, dash: [0.5, 5])).frame(height: 2).padding(.bottom, Space.s1) }
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var stamp: some View {
        switch mark {
        case .given(let day): Stamp(title: stampTitle, day: day, lands: lands)
        case .toStamp(let day):
            StampFace(title: stampTitle, day: day).foregroundStyle(Color.onPaperQuiet)
                .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.onPaperQuiet, style: .init(lineWidth: 1.5, dash: [5, 4])) }
                .padding(3)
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

    var body: some View {
        VStack(spacing: 0) {
            title.font(.cardTitle)
            (day ?? Text(verbatim: "· · · · · ·")).font(.tag)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
    }
}

private struct Stamp: View {
    let title: Text
    let day: Text
    let lands: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDown = false

    var body: some View {
        StampFace(title: title, day: day)
            .foregroundStyle(Color.stamp)
            .overlay { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Color.stamp, lineWidth: 2) }
            .padding(3)
            .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(Color.stamp, lineWidth: 1) }
            .rotationEffect(.degrees(-7))
            .scaleEffect(isDown || reduceMotion ? 1 : 1.6)
            .opacity(isDown ? 1 : 0)
            .sensoryFeedback(.impact(weight: .heavy), trigger: isDown) { _, now in now && lands }
            .task {
                guard !isDown else { return }
                withAnimation(!lands ? nil : reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.36, bounce: 0.3)) { isDown = true }
            }
    }
}

/// Rounded paper with a small notch at each end of the tear line.
nonisolated private struct StickerShape: Shape {
    var tear: CGFloat

    func path(in rect: CGRect) -> Path {
        let paper = Path(roundedRect: rect, cornerRadius: Radius.md)
        guard tear > 0 else { return paper }
        let notches = Path { path in
            for x in [rect.minX, rect.maxX] { path.addEllipse(in: CGRect(x: x - 8, y: rect.minY + tear - 8, width: 16, height: 16)) }
        }
        return paper.subtracting(notches)
    }
}

nonisolated private struct TearLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}
