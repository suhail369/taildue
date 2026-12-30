import SwiftUI

/// A photo that is moved and zoomed behind a window that stands still. What is outside the window stays in view, but dark.
public struct FramedPhoto: View {
    let photo: CGImage
    let shown: CGRect
    let closest: CGFloat
    let smallest: CGSize?
    let moved: (CGRect) -> Void

    /// `shown` is what is in the window, in parts of the photo: 0.5 is its middle. `closest` is how far this shape can be zoomed in.
    /// The window is round. With `smallest`, also in parts of the photo, it has corners that can be pulled into any shape.
    public init(_ photo: CGImage, shown: CGRect, closest: CGFloat, smallest: CGSize? = nil, moved: @escaping (CGRect) -> Void) {
        (self.photo, self.shown, self.closest, self.smallest, self.moved) = (photo, shown, closest, smallest, moved)
    }

    public var body: some View {
        #if canImport(UIKit)
        Framer(photo: photo, shown: shown, closest: closest, smallest: smallest, moved: moved)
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
    let smallest: CGSize?
    let moved: (CGRect) -> Void

    func makeUIView(context: Context) -> FrameView { FrameView(photo, closest: closest, smallest: smallest, shown: shown) }

    func updateUIView(_ view: FrameView, context: Context) {
        view.moved = moved
        view.show(shown, closest: closest)
    }
}

/// The scroll view is only as large as the window, so Apple's own scrolling keeps photo behind all of it, with its usual spring at the edges.
private final class FrameView: UIView, UIScrollViewDelegate, UIGestureRecognizerDelegate {
    var moved: (CGRect) -> Void = { _ in }
    private let hole = UIScrollView()
    private let picture = UIImageView()
    private let shade = CAShapeLayer()
    private let ring = CAShapeLayer()
    private let grips = CAShapeLayer()
    private let size: CGSize
    private let smallest: CGSize?
    private var closest: CGFloat
    /// What the page knows. Only something else is a wish to move the photo from outside, such as with the slider.
    private var shown: CGRect
    private var laidOutFor = CGSize.zero
    private var isFollowing = false
    private var pulled: (corner: FrameCorner, start: CGRect)?

    init(_ photo: CGImage, closest: CGFloat, smallest: CGSize?, shown: CGRect) {
        (size, self.closest, self.smallest, self.shown) = (CGSize(width: photo.width, height: photo.height), closest, smallest, shown)
        super.init(frame: .zero)
        clipsToBounds = true
        hole.delegate = self
        hole.clipsToBounds = false
        hole.contentInsetAdjustmentBehavior = .never
        (hole.showsHorizontalScrollIndicator, hole.showsVerticalScrollIndicator) = (false, false)
        (hole.alwaysBounceHorizontal, hole.alwaysBounceVertical) = (true, true)
        picture.image = UIImage(cgImage: photo)
        picture.frame.size = size
        hole.addSubview(picture)
        hole.contentSize = size
        addSubview(hole)
        shade.fillRule = .evenOdd
        shade.fillColor = UIColor(Color.inkDeep).withAlphaComponent(0.7).cgColor
        for (line, width) in [(ring, 2.0), (grips, 5.0)] {
            line.fillColor = nil
            line.strokeColor = UIColor(Color.onDeep).cgColor
            line.lineWidth = width
        }
        (grips.lineCap, grips.lineJoin) = (.round, .round)
        for part in [shade, ring, grips] { layer.addSublayer(part) }
        guard smallest != nil else { return }
        let pull = UIPanGestureRecognizer(target: self, action: #selector(pull))
        (pull.delegate, pull.maximumNumberOfTouches) = (self, 1)
        addGestureRecognizer(pull)
    }

    required init?(coder: NSCoder) { nil }

    // MARK: The window

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidOutFor, bounds.width > 0, bounds.height > 0 else { return }
        laidOutFor = bounds.size
        settle()
    }

    /// As large as the page allows, in the shape of what is shown.
    private func settle(animated: Bool = false) {
        let most = smallest == nil ? 480 : 700.0
        let room = CGSize(width: min(bounds.width - 2 * Space.s5, most), height: min(bounds.height - 2 * Space.s3, most))
        let shape = CGSize(width: shown.width * size.width, height: shown.height * size.height), scale = min(room.width / shape.width, room.height / shape.height)
        let window = CGSize(width: shape.width * scale, height: shape.height * scale)
        let place = CGRect(x: (bounds.width - window.width) / 2, y: (bounds.height - window.height) / 2, width: window.width, height: window.height)
        let change = { [self] in
            isFollowing = true
            hole.frame = place
            isFollowing = false
            follow()
        }
        guard animated, !UIAccessibility.isReduceMotionEnabled else {
            change()
            return outline(place)
        }
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseInOut, animations: change)
        outline(place, for: 0.3)
    }

    private func outline(_ place: CGRect, for time: Double = 0) {
        let window = smallest == nil ? UIBezierPath(ovalIn: place) : UIBezierPath(rect: place), all = UIBezierPath(rect: bounds), corners = UIBezierPath()
        all.append(window)
        if smallest != nil { for corner in FrameCorner.allCases { corner.grip(on: place, into: corners) } }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (part, path) in [(shade, all), (ring, window), (grips, corners)] {
            if time > 0 {
                let glide = CABasicAnimation(keyPath: "path")
                (glide.fromValue, glide.duration, glide.timingFunction) = (part.path, time, CAMediaTimingFunction(name: .easeInEaseOut))
                part.add(glide, forKey: "path")
            }
            part.path = path.cgPath
        }
        CATransaction.commit()
    }

    // MARK: Moving the photo

    func show(_ wish: CGRect, closest: CGFloat) {
        self.closest = closest
        guard pulled == nil else { return }
        guard abs(wish.minX - shown.minX) + abs(wish.minY - shown.minY) + abs(wish.width - shown.width) + abs(wish.height - shown.height) > 0.0005 else { return }
        let isNewShape = abs(wish.width * shown.height - wish.height * shown.width) > 0.0005 * shown.width * shown.height
        shown = wish
        guard laidOutFor != .zero else { return }
        if isNewShape { settle(animated: true) } else { follow() }
    }

    /// Where the page wants the photo.
    private func follow() {
        isFollowing = true
        let widest = max(hole.bounds.width / size.width, hole.bounds.height / size.height)
        (hole.minimumZoomScale, hole.maximumZoomScale) = (widest, widest * closest)
        hole.setZoomScale(hole.bounds.width / (shown.width * size.width), animated: false)
        hole.setContentOffset(CGPoint(x: shown.minX * hole.contentSize.width, y: shown.minY * hole.contentSize.height), animated: false)
        isFollowing = false
    }

    /// Where the fingers have put it.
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

    // MARK: Pulling at a corner

    /// A finger beside the window moves the photo too, unless it is on a corner.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard bounds.contains(point) else { return nil }
        return smallest != nil && FrameCorner.near(point, of: hole.frame) != nil ? self : hole
    }

    func gestureRecognizer(_ pull: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { touch.view === self }

    /// The photo stands still while the window changes. When the finger lets go, both grow until the window fills the page again.
    @objc private func pull(_ pull: UIPanGestureRecognizer) {
        let way = pull.translation(in: self), finger = pull.location(in: self)
        if pull.state == .began {
            hole.setContentOffset(hole.contentOffset, animated: false)
            pulled = FrameCorner.near(CGPoint(x: finger.x - way.x, y: finger.y - way.y), of: hole.frame).map { ($0, hole.frame) }
        }
        guard let pulled, let smallest else { return }
        let all = hole.contentSize, photo = CGRect(x: hole.frame.minX - hole.contentOffset.x, y: hole.frame.minY - hole.contentOffset.y, width: all.width, height: all.height)
        let least = CGSize(width: max(FrameCorner.reach, smallest.width * all.width), height: max(FrameCorner.reach, smallest.height * all.height))
        let place = pulled.corner.pull(pulled.start, by: way, within: photo.intersection(bounds.insetBy(dx: Space.s2, dy: Space.s2)), least: least)
        isFollowing = true
        hole.minimumZoomScale = min(hole.minimumZoomScale, hole.zoomScale)
        hole.frame = place
        hole.setContentOffset(CGPoint(x: place.minX - photo.minX, y: place.minY - photo.minY), animated: false)
        isFollowing = false
        outline(place)
        report()
        guard [.ended, .cancelled, .failed].contains(pull.state) else { return }
        self.pulled = nil
        settle(animated: true)
    }
}
#endif

/// A corner of the window, and what pulling at it does.
enum FrameCorner: CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight

    /// So near to a corner a finger means that corner. No side gets shorter, or two corners would be under one finger.
    static let reach = 44.0

    private var isLeft: Bool { self == .topLeft || self == .bottomLeft }
    private var isTop: Bool { self == .topLeft || self == .topRight }

    private func point(of place: CGRect) -> CGPoint { CGPoint(x: isLeft ? place.minX : place.maxX, y: isTop ? place.minY : place.maxY) }

    static func near(_ finger: CGPoint, of place: CGRect) -> FrameCorner? {
        func distance(_ corner: FrameCorner) -> CGFloat { hypot(finger.x - corner.point(of: place).x, finger.y - corner.point(of: place).y) }
        return allCases.min { distance($0) < distance($1) }.flatMap { distance($0) <= reach * 0.75 ? $0 : nil }
    }

    /// The opposite corner stays where it is.
    func pull(_ place: CGRect, by way: CGPoint, within limits: CGRect, least: CGSize) -> CGRect {
        let fixed = CGPoint(x: isLeft ? place.maxX : place.minX, y: isTop ? place.maxY : place.minY), corner = point(of: place)
        let x = isLeft ? max(limits.minX, min(fixed.x - least.width, corner.x + way.x)) : min(limits.maxX, max(fixed.x + least.width, corner.x + way.x))
        let y = isTop ? max(limits.minY, min(fixed.y - least.height, corner.y + way.y)) : min(limits.maxY, max(fixed.y + least.height, corner.y + way.y))
        return CGRect(x: min(x, fixed.x), y: min(y, fixed.y), width: abs(x - fixed.x), height: abs(y - fixed.y))
    }

    #if canImport(UIKit)
    func grip(on place: CGRect, into path: UIBezierPath) {
        let end = point(of: place), arm = 18.0
        path.move(to: CGPoint(x: end.x, y: end.y + (isTop ? arm : -arm)))
        path.addLine(to: end)
        path.addLine(to: CGPoint(x: end.x + (isLeft ? arm : -arm), y: end.y))
    }
    #endif
}
