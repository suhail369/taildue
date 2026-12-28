import SwiftUI

/// A photo that is moved and zoomed behind a round window. What is outside the window stays in view, but dark.
public struct FramedPhoto: View {
    let photo: CGImage
    let shown: CGRect
    let closest: CGFloat
    let moved: (CGRect) -> Void

    /// `shown` is the square in the window, in parts of the photo: 0.5 is its middle.
    public init(_ photo: CGImage, shown: CGRect, closest: CGFloat, moved: @escaping (CGRect) -> Void) {
        (self.photo, self.shown, self.closest, self.moved) = (photo, shown, closest, moved)
    }

    public var body: some View {
        #if canImport(UIKit)
        Framer(photo: photo, shown: shown, closest: closest, moved: moved)
        #else
        Image(decorative: photo, scale: 1).resizable().scaledToFit()
        #endif
    }
}

#if canImport(UIKit)
private struct Framer: UIViewRepresentable {
    let photo: CGImage
    let shown: CGRect
    let closest: CGFloat
    let moved: (CGRect) -> Void

    func makeUIView(context: Context) -> FrameView { FrameView(photo, closest: closest, shown: shown) }

    func updateUIView(_ view: FrameView, context: Context) {
        view.moved = moved
        view.show(shown)
    }
}

/// The scroll view is only as large as the window, so Apple's own scrolling keeps photo behind all of it, with its usual spring at the edges.
private final class FrameView: UIView, UIScrollViewDelegate {
    var moved: (CGRect) -> Void = { _ in }
    private let hole = UIScrollView()
    private let picture = UIImageView()
    private let shade = CAShapeLayer()
    private let ring = CAShapeLayer()
    private let closest: CGFloat
    /// What the page knows. Only something else is a wish to move the photo from outside, such as with the slider.
    private var shown: CGRect
    private var laidOutFor = CGSize.zero
    private var isFollowing = false

    init(_ photo: CGImage, closest: CGFloat, shown: CGRect) {
        (self.closest, self.shown) = (closest, shown)
        super.init(frame: .zero)
        clipsToBounds = true
        hole.delegate = self
        hole.clipsToBounds = false
        hole.contentInsetAdjustmentBehavior = .never
        (hole.showsHorizontalScrollIndicator, hole.showsVerticalScrollIndicator) = (false, false)
        (hole.alwaysBounceHorizontal, hole.alwaysBounceVertical) = (true, true)
        picture.image = UIImage(cgImage: photo)
        picture.frame.size = CGSize(width: photo.width, height: photo.height)
        hole.addSubview(picture)
        hole.contentSize = picture.frame.size
        addSubview(hole)
        shade.fillRule = .evenOdd
        shade.fillColor = UIColor(Color.inkDeep).withAlphaComponent(0.7).cgColor
        ring.fillColor = nil
        ring.strokeColor = UIColor(Color.onDeep).cgColor
        ring.lineWidth = 2
        layer.addSublayer(shade)
        layer.addSublayer(ring)
    }

    required init?(coder: NSCoder) { nil }

    /// A finger beside the window moves the photo too.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { bounds.contains(point) ? hole : nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidOutFor, bounds.width > 0, bounds.height > 0, let photo = picture.image else { return }
        laidOutFor = bounds.size
        let side = min(bounds.width - 2 * Space.s5, bounds.height - 2 * Space.s3, 480), place = CGRect(x: (bounds.width - side) / 2, y: (bounds.height - side) / 2, width: side, height: side)
        let round = UIBezierPath(ovalIn: place), all = UIBezierPath(rect: bounds)
        all.append(round)
        (shade.path, ring.path) = (all.cgPath, round.cgPath)
        isFollowing = true
        hole.frame = place
        let widest = side / min(photo.size.width, photo.size.height)
        (hole.minimumZoomScale, hole.maximumZoomScale) = (widest, widest * closest)
        isFollowing = false
        follow()
    }

    func show(_ wish: CGRect) {
        guard abs(wish.minX - shown.minX) + abs(wish.minY - shown.minY) + abs(wish.width - shown.width) > 0.0005 else { return }
        shown = wish
        if laidOutFor != .zero { follow() }
    }

    private func follow() {
        guard let photo = picture.image else { return }
        isFollowing = true
        hole.setZoomScale(hole.bounds.width / (shown.width * photo.size.width), animated: false)
        hole.setContentOffset(CGPoint(x: shown.minX * hole.contentSize.width, y: shown.minY * hole.contentSize.height), animated: false)
        isFollowing = false
    }

    private func report() {
        let size = hole.contentSize
        guard !isFollowing, size.width > 0, size.height > 0 else { return }
        // At the edges the photo springs back. What counts is where it will rest.
        let wide = min(1, hole.bounds.width / size.width), high = min(1, hole.bounds.height / size.height)
        shown = CGRect(x: min(1 - wide, max(0, hole.contentOffset.x / size.width)), y: min(1 - high, max(0, hole.contentOffset.y / size.height)), width: wide, height: high)
        moved(shown)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { picture }

    func scrollViewDidScroll(_ scrollView: UIScrollView) { report() }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { report() }
}
#endif
