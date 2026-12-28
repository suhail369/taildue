/// Which square of a photo becomes the pet's picture, in pixels of the upright photo.
/// The photo moves behind a round window that stands still. There is always photo behind all of the window.
public struct PhotoCrop: Equatable, Sendable {
    /// With fewer pixels than this, the largest picture of a pet in the app would look blurred.
    static let fewest = 400.0
    /// Closer than this, a tap of a finger moves the photo further than anybody means to.
    static let limit = 6.0

    public let width: Double
    public let height: Double
    public private(set) var x: Double
    public private(set) var y: Double
    public private(set) var side: Double

    /// Starts with as much of the photo as fits, from the middle.
    public init(width: Int, height: Int) {
        (self.width, self.height) = (Double(max(1, width)), Double(max(1, height)))
        side = min(self.width, self.height)
        (x, y) = ((self.width - side) / 2, (self.height - side) / 2)
    }

    private var widest: Double { min(width, height) }

    /// How far the owner can zoom in. 1 means not at all, because the photo is small already.
    public var closest: Double { min(PhotoCrop.limit, max(1, widest / PhotoCrop.fewest)) }

    public var zoom: Double { widest / side }

    /// Whatever is asked for, the square stays inside the photo.
    public mutating func show(x: Double, y: Double, side: Double) {
        self.side = min(widest, max(widest / closest, side))
        self.x = min(width - self.side, max(0, x))
        self.y = min(height - self.side, max(0, y))
    }

    /// What is in the middle stays there.
    public mutating func zoom(to zoom: Double) {
        let new = widest / min(closest, max(1, zoom))
        show(x: x + (side - new) / 2, y: y + (side - new) / 2, side: new)
    }

    /// In parts of the window, for people who cannot drag. 0.2 to the right shows a fifth more of what is on the right.
    public mutating func move(right: Double = 0, down: Double = 0) { show(x: x + right * side, y: y + down * side, side: side) }
}
