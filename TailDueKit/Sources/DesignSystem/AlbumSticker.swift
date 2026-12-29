import SwiftUI

/// A dose on a pet's page: smaller than `DoseSticker`, because two of them lie on one path.
public struct AlbumSticker<Photo: View>: View {
    let title: Text
    let symbol: String
    let color: PetColor
    let stampTitle: Text
    let day: Text
    let details: [Text]
    let turn: Double
    let hasPhoto: Bool
    let open: (() -> Void)?
    let photo: Photo
    @Environment(\.dynamicTypeSize) private var textSize

    /// Without `open` it can only be read. Without a photo, and no way to add one, the details take its place. The photo is a button of its own, so it lies on the sticker and is not a part of it.
    public init(title: Text, symbol: String, color: PetColor, stampTitle: Text = Text("Given"), day: Text, details: [Text] = [], turn: Double = 0, hasPhoto: Bool = true, open: (() -> Void)? = nil, @ViewBuilder photo: () -> Photo) {
        (self.title, self.symbol, self.color, self.stampTitle, self.day, self.details, self.turn, self.hasPhoto, self.open, self.photo) = (title, symbol, color, stampTitle, day, details, turn, hasPhoto, open, photo())
    }

    public var body: some View {
        Group { if let open { Button(action: open) { paper }.buttonStyle(.plain) } else { paper } }
            // VoiceOver reads the dose first, and then its photo.
            .accessibilitySortPriority(1)
            .overlayPreferenceValue(PhotoPlace.self) { place in
                GeometryReader { space in
                    if let place { photo.frame(width: space[place].width, height: space[place].height).position(x: space[place].midX, y: space[place].midY) }
                }
            }
            .accessibilityElement(children: .contain)
            .environment(\.colorScheme, .light)
            .rotationEffect(.degrees(turn))
    }

    private var paper: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s2) {
                title.font(.rowTitle).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: symbol).font(.detail).opacity(0.5).accessibilityHidden(true)
            }
            .padding(.horizontal, Space.s3)
            .padding(.vertical, Space.s2)
            .foregroundStyle(color.text)
            .background(color.fill, in: .rect)
            Color.onPaper.frame(height: 2)
            VStack(alignment: .leading, spacing: Space.s1) {
                if textSize.isAccessibilitySize {
                    Stamp(title: stampTitle, day: day, lands: false, isSmall: true).padding(.vertical, Space.s3)
                } else {
                    HStack(alignment: hasPhoto ? .center : .top, spacing: 0) {
                        if hasPhoto { photoPlace } else { written }
                        Spacer(minLength: Space.s1)
                        Stamp(title: stampTitle, day: day, lands: false, isSmall: true)
                    }
                }
                if hasPhoto || textSize.isAccessibilitySize { written }
                if hasPhoto, textSize.isAccessibilitySize { photoPlace }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, Space.s2)
        }
        .stickerPaper()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var written: some View {
        if !details.isEmpty {
            VStack(alignment: .leading, spacing: 0) { ForEach(details.indices, id: \.self) { details[$0] } }
                .font(.footnote)
                .foregroundStyle(Color.onPaperQuiet)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var photoPlace: some View { Color.clear.frame(width: 44, height: 44).anchorPreference(key: PhotoPlace.self, value: .bounds) { $0 } }
}

private struct PhotoPlace: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

/// Lays the stickers along a path to the place that is still empty. The last view is that place, and the others are stickers.
/// With very large text everything lies straight and below each other.
public struct Album: Layout {
    let isStraight: Bool

    public init(isStraight: Bool) { self.isStraight = isStraight }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        return CGSize(width: width, height: spots(for: subviews, width: width).last?.maxY ?? 0)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, spot) in zip(subviews, spots(for: subviews, width: bounds.width)) {
            // Without a height, so that rounding never cuts off a line.
            view.place(at: CGPoint(x: bounds.minX + spot.minX, y: bounds.minY + spot.minY), proposal: ProposedViewSize(width: spot.width, height: nil))
        }
    }

    private func spots(for subviews: Subviews, width: CGFloat) -> [CGRect] {
        var spots: [CGRect] = []
        for (index, view) in subviews.enumerated() {
            let isPlace = index == subviews.count - 1, above = spots.last
            // A sticker takes half the page, or more when its words need it.
            let own = isPlace || isStraight ? width : min(width, max(width * 0.51, view.sizeThatFits(.unspecified).width.rounded(.up)))
            let height = view.sizeThatFits(ProposedViewSize(width: own, height: nil)).height
            let isRight = !isPlace && !isStraight && index % 2 == 1
            // Two stickers may reach past each other only when they are not on top of each other.
            let isBeside = isRight && (above?.maxX ?? 0) + own <= width + 14
            let y = above.map { isBeside ? $0.maxY - 34 : $0.maxY + (isPlace ? Space.s5 : Space.s3) } ?? 0
            spots.append(CGRect(x: isRight ? width - own : 0, y: y, width: own, height: height))
        }
        return spots
    }
}

/// The path below the stickers. Its ends are hidden by what lies on it.
public struct AlbumPath: View {
    let stickers: Int

    public init(stickers: Int) { self.stickers = stickers }

    public var body: some View {
        if stickers > 0 {
            Way(isLong: stickers > 1).stroke(Color.path, style: .init(lineWidth: 24, lineCap: .round))
                .overlay { Way(isLong: stickers > 1).stroke(Color.pathDots, style: .init(lineWidth: 4, lineCap: .round, dash: [1, 12])) }
                .accessibilityHidden(true)
        }
    }
}

nonisolated private struct Way: Shape {
    let isLong: Bool

    func path(in rect: CGRect) -> Path {
        func place(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y) }
        return Path { path in
            path.move(to: place(0.2, 0.12))
            if isLong {
                path.addCurve(to: place(0.75, 0.4), control1: place(0.82, 0.03), control2: place(0.92, 0.2))
                path.addCurve(to: place(0.16, 0.76), control1: place(0.55, 0.62), control2: place(0.08, 0.5))
            } else {
                path.addCurve(to: place(0.72, 0.7), control1: place(0.95, 0.02), control2: place(0.95, 0.4))
            }
        }
    }
}

/// The place in the album that is still empty: this is what is due.
public struct EmptyPlace<Content: View>: View {
    let content: Content

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) { content }
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surface, in: .rect(cornerRadius: Radius.lg))
            .overlay { RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Color.ink, style: .init(lineWidth: 2.5, lineCap: .round, dash: [8, 7])) }
    }
}
