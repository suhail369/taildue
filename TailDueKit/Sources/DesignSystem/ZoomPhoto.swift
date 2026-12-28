import SwiftUI

/// A photo to look at closely: pinch, or tap twice.
public struct ZoomPhoto: View {
    let photo: CGImage
    let fills: Bool

    /// `fills` starts at the full width, which is easier to read from, and leaves the rest to scrolling.
    public init(_ photo: CGImage, fills: Bool = false) { (self.photo, self.fills) = (photo, fills) }

    public var body: some View {
        #if canImport(UIKit)
        Zoomer(photo: photo, fills: fills)
        #else
        Image(decorative: photo, scale: 1).resizable().scaledToFit()
        #endif
    }
}

#if canImport(UIKit)
private struct Zoomer: UIViewRepresentable {
    let photo: CGImage
    let fills: Bool

    func makeUIView(context: Context) -> ZoomView { ZoomView(fills: fills) }

    func updateUIView(_ view: ZoomView, context: Context) { view.show(photo) }
}

/// SwiftUI has no scroll view that zooms.
private final class ZoomView: UIScrollView, UIScrollViewDelegate {
    private let picture = UIImageView()
    private let fills: Bool
    private var shown: CGImage?
    private var laidOutFor = CGSize.zero

    init(fills: Bool) {
        self.fills = fills
        super.init(frame: .zero)
        delegate = self
        (showsHorizontalScrollIndicator, showsVerticalScrollIndicator) = (false, false)
        contentInsetAdjustmentBehavior = .never
        addSubview(picture)
        let twice = UITapGestureRecognizer(target: self, action: #selector(tappedTwice))
        twice.numberOfTapsRequired = 2
        addGestureRecognizer(twice)
    }

    required init?(coder: NSCoder) { nil }

    func show(_ photo: CGImage) {
        guard shown !== photo else { return }
        (shown, laidOutFor) = (photo, .zero)
        picture.image = UIImage(cgImage: photo)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let shown, bounds.width > 0, bounds.height > 0 else { return }
        if laidOutFor != bounds.size {
            let size = CGSize(width: shown.width, height: shown.height)
            let wide = bounds.width / size.width, whole = min(wide, bounds.height / size.height)
            // Only the height changes when the keyboard opens. The owner is reading from this very spot, so it stays.
            let isNew = laidOutFor.width != bounds.width
            laidOutFor = bounds.size
            if isNew {
                (minimumZoomScale, maximumZoomScale, zoomScale) = (1, 1, 1)
                picture.frame = CGRect(origin: .zero, size: size)
                contentSize = size
            }
            (minimumZoomScale, maximumZoomScale) = (whole, max(whole * 6, wide * 4))
            if isNew { (zoomScale, contentOffset) = (fills ? wide : whole, .zero) } else if zoomScale < whole { zoomScale = whole }
        }
        centre()
    }

    /// A photo smaller than the screen stands in the middle.
    private func centre() {
        let x = max(0, (bounds.width - picture.frame.width) / 2), y = max(0, (bounds.height - picture.frame.height) / 2)
        picture.frame.origin = CGPoint(x: x, y: y)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { picture }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { centre() }

    @objc private func tappedTwice(_ tap: UITapGestureRecognizer) {
        guard zoomScale < minimumZoomScale * 2 else { return setZoomScale(minimumZoomScale, animated: true) }
        let place = tap.location(in: picture), side = CGSize(width: bounds.width / (minimumZoomScale * 3), height: bounds.height / (minimumZoomScale * 3))
        zoom(to: CGRect(x: place.x - side.width / 2, y: place.y - side.height / 2, width: side.width, height: side.height), animated: true)
    }
}
#endif
