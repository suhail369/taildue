/// Which part of a booklet photo is cut out, in pixels of the upright photo.
/// A pet's picture is always a square. Stickers come in any shape, so here the owner can pull at the corners too.
public struct StickerCut: Equatable, Sendable {
    /// With fewer pixels than this across, nothing that is printed on a sticker can be read.
    static let fewest = 80.0
    /// A smaller photo is a sticker already, or one from a chat on which a part of it cannot be read.
    static let smallestPage = 600

    public let width: Double
    public let height: Double
    public private(set) var x = 0.0
    public private(set) var y = 0.0
    public private(set) var wide: Double
    public private(set) var high: Double

    /// Starts in the middle of the page with a wide shape, because most stickers are wide.
    public init(width: Int, height: Int) {
        (self.width, self.height) = (Double(max(1, width)), Double(max(1, height)))
        (wide, high) = (self.width, self.height)
        let start = self.width * 0.8
        show(x: (self.width - start) / 2, y: (self.height - start / 2) / 2, wide: start, high: start / 2)
    }

    public static func isWorthIt(width: Int, height: Int) -> Bool { min(width, height) >= smallestPage }

    /// No side can get shorter than this. A photo can be smaller than that itself.
    public var shortest: (wide: Double, high: Double) { (min(width, StickerCut.fewest), min(height, StickerCut.fewest)) }

    /// How much larger the same shape could be before it reaches an edge of the photo. 1 is as far out as it goes.
    public var zoom: Double { min(width / wide, height / high) }

    /// How far the owner can zoom in with this shape.
    public var closest: Double { max(1, zoom * min(wide / shortest.wide, high / shortest.high)) }

    /// Whatever is asked for, the part stays inside the photo.
    public mutating func show(x: Double, y: Double, wide: Double, high: Double) {
        self.wide = min(width, max(shortest.wide, wide))
        self.high = min(height, max(shortest.high, high))
        self.x = min(width - self.wide, max(0, x))
        self.y = min(height - self.high, max(0, y))
    }

    /// Keeps the shape, and what is in the middle stays there.
    public mutating func zoom(to wish: Double) {
        let change = zoom / min(closest, max(1, wish))
        stretch(wide: change, high: change)
    }

    /// In parts of what is shown, for people who cannot drag. 0.2 to the right shows a fifth more of what is on the right.
    public mutating func move(right: Double = 0, down: Double = 0) { show(x: x + right * wide, y: y + down * high, wide: wide, high: high) }

    /// Changes the shape around its middle, for people who cannot pull at a corner. 1.2 is a fifth more.
    public mutating func stretch(wide byWidth: Double = 1, high byHeight: Double = 1) {
        let wide = min(width, max(shortest.wide, self.wide * byWidth)), high = min(height, max(shortest.high, self.high * byHeight))
        show(x: x + (self.wide - wide) / 2, y: y + (self.high - high) / 2, wide: wide, high: high)
    }
}
