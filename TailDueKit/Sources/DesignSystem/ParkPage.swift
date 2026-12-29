import SwiftUI

/// A page that comes up over the park like a sheet of paper. The pet holds it with its paws, or sits on its edge.
/// It goes into a scroll view, and the park scrolls away with it.
public struct ParkPage<Content: View>: View {
    let sky: ParkScene.Sky
    let picture: PetPicture
    let color: PetColor
    let place: ParkPet.Place
    let content: Content
    /// The sky is still behind the clock and the buttons.
    @State private var isBehindBars = true

    public init(sky: ParkScene.Sky = .day, picture: PetPicture, color: PetColor, place: ParkPet.Place, @ViewBuilder content: () -> Content) {
        (self.sky, self.picture, self.color, self.place, self.content) = (sky, picture, color, place, content())
    }

    private var width: CGFloat { place == .holding ? 160 : 112 }
    private var height: CGFloat { place == .holding ? 104 : 130 }
    /// Behind the bars, and when the page is pulled down.
    private let above: CGFloat = 700

    public var body: some View {
        VStack(spacing: 0) {
            ParkPet(picture, color: color, place: place, width: width)
                // The chin is behind the page that it holds.
                .offset(y: place == .holding ? width * 0.115 : Space.s1)
                .frame(maxWidth: .infinity)
                .frame(height: height, alignment: .bottom)
                .onGeometryChange(for: Bool.self) { $0.frame(in: .global).maxY > 70 } action: { isBehindBars = $0 }
            content
                .page()
                // Below the paws.
                .padding(.top, place == .holding ? Space.s4 : 0)
                .background(Color.ground, in: .rect(topLeadingRadius: Radius.xl, topTrailingRadius: Radius.xl))
                .overlay(alignment: .top) { if place == .holding { ParkPaws(picture, width: width).offset(y: -width * 0.062) } }
        }
        .background(alignment: .top) { ParkScene(sky: sky, hills: .low).frame(height: above + height + Radius.xl).offset(y: -above) }
        .topBar(looks: bars)
    }

    private var bars: ColorScheme? { if case .of(let color) = sky, isBehindBars { color.bars } else { nil } }
}

/// A few pieces of coloured paper that fall once. With reduced motion they are simply there.
public struct Confetti: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDown = false

    public init() {}

    public var body: some View {
        Canvas { context, size in
            for piece in Self.pieces {
                let spot = CGAffineTransform(translationX: piece.x * size.width, y: piece.y * size.height).rotated(by: piece.turn)
                switch piece.shape {
                case .dot: context.fill(Path(ellipseIn: CGRect(x: -4, y: -4, width: 8, height: 8)).applying(spot), with: .color(piece.color))
                case .strip: context.fill(Path(roundedRect: CGRect(x: -7, y: -3.5, width: 14, height: 7), cornerRadius: 2).applying(spot), with: .color(piece.color))
                case .curl:
                    let curl = Path { path in
                        path.move(to: CGPoint(x: -11, y: 2))
                        path.addQuadCurve(to: CGPoint(x: 0, y: 0), control: CGPoint(x: -6, y: -9))
                        path.addQuadCurve(to: CGPoint(x: 11, y: -2), control: CGPoint(x: 6, y: 9))
                    }
                    context.stroke(curl.applying(spot), with: .color(piece.color), style: .init(lineWidth: 4, lineCap: .round))
                }
            }
        }
        .offset(y: isDown || reduceMotion ? 0 : -160)
        .opacity(isDown || reduceMotion ? 1 : 0)
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { isDown = true } }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private enum Shape: CaseIterable { case dot, strip, curl }

    /// Always the same ones, and none in the middle, where the words and the pet are.
    private static let pieces: [(x: CGFloat, y: CGFloat, turn: CGFloat, shape: Shape, color: Color)] = {
        let spots: [(CGFloat, CGFloat)] = [(0.06, 0.06), (0.13, 0.2), (0.05, 0.36), (0.16, 0.45), (0.09, 0.58), (0.2, 0.68), (0.06, 0.77), (0.17, 0.9), (0.31, 0.52),
                                          (0.94, 0.08), (0.86, 0.19), (0.95, 0.31), (0.84, 0.43), (0.93, 0.54), (0.8, 0.65), (0.95, 0.74), (0.85, 0.88), (0.7, 0.5)]
        let colors: [Color] = [.action, .paper, .leafTop, .petSky, .parkNear, .petRose, .paper]
        return spots.enumerated().map { index, spot in (spot.0, spot.1, CGFloat(index * 47 % 60) / 20 - 1.5, Shape.allCases[index % 3], colors[index % colors.count]) }
    }()
}
