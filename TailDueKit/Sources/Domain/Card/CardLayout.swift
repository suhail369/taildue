/// Where everything stands on the pages of the PDF. It works with heights that were measured before, so it can be tested without drawing.
public struct CardLayout: Equatable, Sendable {
    public enum Block: Hashable, Sendable {
        /// The pet, on page 1.
        case head
        /// The pet's name again, on every other page, because printed pages get separated.
        case title
        case allergy(Int)
        case tableHead
        case line(Int)
        case vet
        /// Says where to look, when the photos did not fit below the facts.
        case photosOn(page: Int)
        case photoRow(Int)
    }

    public struct Spot: Equatable, Sendable {
        public let block: Block
        /// From the top of the page's own area.
        public let top: Double
    }

    public struct Heights: Sendable {
        public var head, title, tableHead, photosOn: Double
        public var allergies, lines, photoRows: [Double]
        /// Nil without a usual vet.
        public var vet: Double?

        public init(head: Double, title: Double, allergies: [Double], tableHead: Double, lines: [Double], vet: Double?, photosOn: Double, photoRows: [Double]) {
            (self.head, self.title, self.tableHead, self.photosOn) = (head, title, tableHead, photosOn)
            (self.allergies, self.lines, self.photoRows, self.vet) = (allergies, lines, photoRows, vet)
        }
    }

    public private(set) var pages: [[Spot]] = [[]]
    private var y = 0.0

    /// `room` is the height of a page without its margins and its last lines.
    public init(_ heights: Heights, room: Double) {
        add(.head, heights.head)
        func turnPage() {
            pages.append([])
            y = 0
            add(.title, heights.title)
        }
        for (index, height) in heights.allergies.enumerated() {
            if y + height > room { turnPage() }
            add(.allergy(index), height)
        }
        for (index, height) in heights.lines.enumerated() {
            // The names of the columns never stand alone at the end of a page, and are repeated on the next one.
            let isFirst = index == 0
            if y + height + (isFirst ? heights.tableHead : 0) > room { turnPage(); add(.tableHead, heights.tableHead) } else if isFirst { add(.tableHead, heights.tableHead) }
            add(.line(index), height)
        }
        if let vet = heights.vet {
            if y + vet > room { turnPage() }
            add(.vet, vet)
        }
        guard !heights.photoRows.isEmpty else { return }
        if y + heights.photoRows.reduce(0, +) > room {
            if y + heights.photosOn <= room { add(.photosOn(page: pages.count + 1), heights.photosOn) }
            turnPage()
        }
        for (index, height) in heights.photoRows.enumerated() {
            if y + height > room { turnPage() }
            add(.photoRow(index), height)
        }
    }

    private mutating func add(_ block: Block, _ height: Double) {
        pages[pages.count - 1].append(Spot(block: block, top: y))
        y += height
    }
}
