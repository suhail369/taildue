import SwiftUI

/// Where the pets live: hills below a sky, and night in dark mode. Nothing in it has to be read or tapped.
/// It is drawn up from its lower edge. Everything above the sun is empty sky, so it can go on behind the bars and when the page is pulled down.
public struct ParkScene: View {
    /// How much of the hills is seen. On a pet's page and card they stay below the pet's name, which has to be readable on any colour.
    public enum Hills: CGFloat { case high = 152, low = 58, card = 44 }
    public enum Sky {
        case day
        /// The evening after something was recorded.
        case gold
        case of(PetColor)
    }
    let sky: Sky
    let hills: Hills
    let hasSun: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize

    /// Without a sun where words stand in the sky.
    public init(sky: Sky = .day, hills: Hills = .high, hasSun: Bool = true) { (self.sky, self.hills, self.hasSun) = (sky, hills, hasSun) }

    private var petColor: PetColor? { if case .of(let color) = sky { color } else { nil } }

    public var body: some View {
        Canvas { context, size in
            let crest = size.height - hills.rawValue
            drawSky(in: &context, size: size, crest: crest)
            if hasSun, case .day = sky { drawSun(in: &context, at: CGPoint(x: size.width * 0.65, y: crest - 140)) }
            // Behind white letters on a dark colour of the owner's own, a white cloud would hide them.
            if petColor?.isOwn != true {
                cloud(in: &context, x: -20, y: crest - 104, scale: 0.8)
                cloud(in: &context, x: size.width * 0.5, y: crest - 80, scale: 0.62)
            }
            hill(in: &context, size: size, from: crest, .init(x: 0.2, y: -60), .init(x: 0.42, y: -52), .init(x: 0.6, y: -14), then: (.init(x: 0.76, y: -56), .init(x: 0.92, y: -44), .init(x: 1, y: -16)), .parkFar)
            // A very large title reaches down to where a tree would stand.
            if petColor == nil, !textSize.isAccessibilitySize {
                tree(in: &context, x: 34, y: crest + 26, scale: 0.86)
                tree(in: &context, x: size.width - 34, y: crest + 20, scale: 0.7)
            }
            hill(in: &context, size: size, from: crest + 36, .init(x: 0.25, y: -42), .init(x: 0.55, y: -32), .init(x: 1, y: 8), .parkMid)
            if hills == .high {
                hill(in: &context, size: size, from: crest + 92, .init(x: 0.3, y: -34), .init(x: 0.7, y: -34), .init(x: 1, y: 0), .parkNear)
                flower(in: &context, x: 26, y: crest + 60)
                flower(in: &context, x: size.width - 24, y: crest + 54)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawSky(in context: inout GraphicsContext, size: CGSize, crest: CGFloat) {
        let all = Path(CGRect(origin: .zero, size: size))
        func fade(_ colors: [Color], over height: CGFloat) -> GraphicsContext.Shading { .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: 0, y: crest - height), endPoint: CGPoint(x: 0, y: crest + 60)) }
        switch sky {
        case .day: context.fill(all, with: fade([.parkSky, .parkSkyLow], over: 240))
        case .gold: context.fill(all, with: fade([.parkGold, .parkGoldLow], over: 420))
        case .of(let color): context.fill(all, with: .color(color.fill))
        }
        guard scheme == .dark, petColor?.isOwn != true, hills != .card else { return }
        let stars: [(CGFloat, CGFloat, CGFloat)] = [(0.07, -100, 1.6), (0.23, -208, 1.4), (0.42, -184, 2.0), (0.53, -218, 1.4), (0.82, -98, 1.8), (0.93, -138, 1.4), (0.33, -98, 1.3), (0.6, -98, 1.6)]
        for (x, y, radius) in stars {
            context.fill(circle(CGPoint(x: size.width * x, y: crest + y), radius), with: .color(.pathDots))
        }
    }

    private func drawSun(in context: inout GraphicsContext, at middle: CGPoint) {
        if scheme == .dark {
            context.fill(circle(middle, 32).subtracting(circle(CGPoint(x: middle.x + 14, y: middle.y - 9), 28)), with: .color(.parkSun))
        } else {
            context.fill(circle(middle, 54), with: .color(.parkSun.opacity(0.35)))
            context.fill(circle(middle, 38), with: .color(.parkSun))
        }
    }

    private func circle(_ middle: CGPoint, _ radius: CGFloat) -> Path { Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2)) }

    /// The points are a share of the width, and a distance from where the hill starts at the left edge.
    private func hill(in context: inout GraphicsContext, size: CGSize, from y: CGFloat, _ first: CGPoint, _ second: CGPoint, _ end: CGPoint, then more: (CGPoint, CGPoint, CGPoint)? = nil, _ color: Color) {
        func place(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x * size.width, y: y + point.y) }
        let shape = Path { path in
            path.move(to: CGPoint(x: 0, y: y))
            path.addCurve(to: place(end), control1: place(first), control2: place(second))
            if let more { path.addCurve(to: place(more.2), control1: place(more.0), control2: place(more.1)) }
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.addLine(to: CGPoint(x: 0, y: size.height))
        }
        context.fill(shape, with: .color(color))
    }

    private func cloud(in context: inout GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        var shape = Path(roundedRect: CGRect(x: 0, y: 22, width: 96, height: 26), cornerRadius: 13)
        shape = shape.union(circle(CGPoint(x: 34, y: 24), 20)).union(circle(CGPoint(x: 60, y: 18), 24))
        context.fill(shape.applying(CGAffineTransform(translationX: x, y: y).scaledBy(x: scale, y: scale)), with: .color(.parkCloud.opacity(scheme == .dark ? 0.5 : 0.85)))
    }

    private func tree(in context: inout GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat) {
        let place = CGAffineTransform(translationX: x, y: y).scaledBy(x: scale, y: scale)
        context.fill(Path(roundedRect: CGRect(x: -6, y: -46, width: 12, height: 50), cornerRadius: 5).applying(place), with: .color(.parkTrunk))
        context.fill(circle(CGPoint(x: 0, y: -74), 38).applying(place), with: .color(.parkTree))
        for spot in [circle(CGPoint(x: -14, y: -86), 9), circle(CGPoint(x: 14, y: -66), 7)] { context.fill(spot.applying(place), with: .color(.parkLeaf)) }
    }

    private func flower(in context: inout GraphicsContext, x: CGFloat, y: CGFloat) {
        context.fill(Path(roundedRect: CGRect(x: x - 1.5, y: y, width: 3, height: 19), cornerRadius: 1.5), with: .color(.parkTree))
        for (across, down) in [(0, -6), (6, -1), (4, 5), (-4, 5), (-6, -1)] { context.fill(circle(CGPoint(x: x + CGFloat(across), y: y + CGFloat(down)), 4.6), with: .color(.paper)) }
        context.fill(circle(CGPoint(x: x, y: y), 3.6), with: .color(.parkSun))
    }
}
