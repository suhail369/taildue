import Foundation

/// Several files in one, in the format every computer and phone can open. Nothing is compressed, because photos do not get smaller.
enum Zip {
    enum Problem: Error { case damaged, tooLarge }

    static func isZip(_ data: Data) -> Bool { data.starts(with: [0x50, 0x4B, 3, 4]) }

    /// Lets the reader notice damage. Zip prescribes CRC-32.
    static func checksum(_ data: Data) -> UInt32 {
        ~data.reduce(~0) { crc, byte in table[Int(UInt8(truncatingIfNeeded: crc) ^ byte)] ^ (crc >> 8) }
    }

    private static let table: [UInt32] = (0..<256).map { index in
        (0..<8).reduce(UInt32(index)) { value, _ in value & 1 == 1 ? 0xEDB8_8320 ^ (value >> 1) : value >> 1 }
    }

    /// Writes one file after another, so all photos together never have to fit in memory.
    struct Writer {
        private let handle: FileHandle
        private var directory = Data(), size = 0, count = 0

        init(_ url: URL) throws {
            try Data().write(to: url)
            handle = try FileHandle(forWritingTo: url)
        }

        mutating func add(_ name: String, _ content: Data) throws {
            let start = size, name = Data(name.utf8)
            // What the format can hold.
            guard start + content.count < Int(UInt32.max) - 10_000_000, count < Int(UInt16.max) else { throw Problem.tooLarge }
            var details = Data()
            // Version 2.0, names in UTF-8, not compressed, and 1 January 1980, the earliest date a zip can hold.
            for number in [20, 0x0800, 0, 0, 0x0021] as [UInt16] { details.append(number: number) }
            for number in [Zip.checksum(content), UInt32(content.count), UInt32(content.count)] { details.append(number: number) }
            details.append(number: UInt16(name.count))
            details.append(number: UInt16(0))

            directory.append(number: UInt32(0x0201_4B50))
            directory.append(number: UInt16(20))
            directory += details + Data(count: 10)
            directory.append(number: UInt32(start))
            directory += name

            var header = Data()
            header.append(number: UInt32(0x0403_4B50))
            try put(header + details + name)
            try put(content)
            count += 1
        }

        mutating func finish() throws {
            let start = size
            var end = directory
            end.append(number: UInt32(0x0605_4B50))
            for number in [0, 0, UInt16(count), UInt16(count)] { end.append(number: number) }
            for number in [UInt32(directory.count), UInt32(start)] { end.append(number: number) }
            end.append(number: UInt16(0))
            try put(end)
            try handle.close()
        }

        private mutating func put(_ data: Data) throws {
            try handle.write(contentsOf: data)
            size += data.count
        }
    }

    /// A zip opened for reading. Each file inside is checked when it is asked for.
    struct Reader {
        private struct Item { let method, sum, size, start: Int }

        private let zip: Data
        private var items: [String: Item] = [:]

        var names: Set<String> { Set(items.keys) }

        init(_ file: Data) throws {
            zip = file.startIndex == 0 ? file : Data(file)
            let zip = zip, endSize = 22, longestComment = 65_535
            let end = stride(from: zip.count - endSize, through: max(0, zip.count - endSize - longestComment), by: -1).first { (try? zip.number(4, at: $0)) == 0x0605_4B50 }
            guard let end else { throw Problem.damaged }
            var place = try zip.number(4, at: end + 16)
            for _ in 0..<(try zip.number(2, at: end + 10)) {
                guard try zip.number(4, at: place) == 0x0201_4B50 else { throw Problem.damaged }
                let nameSize = try zip.number(2, at: place + 28), name = String(decoding: try zip.part(nameSize, at: place + 46), as: UTF8.self)
                items[name] = Item(method: try zip.number(2, at: place + 10), sum: try zip.number(4, at: place + 16), size: try zip.number(4, at: place + 24), start: try zip.number(4, at: place + 42))
                place += 46 + nameSize + (try zip.number(2, at: place + 30)) + (try zip.number(2, at: place + 32))
            }
        }

        func content(_ name: String) throws -> Data {
            guard let item = items[name], item.method == 0, try zip.number(4, at: item.start) == 0x0403_4B50 else { throw Problem.damaged }
            let names = try zip.number(2, at: item.start + 26) + zip.number(2, at: item.start + 28)
            let content = try zip.part(item.size, at: item.start + 30 + names)
            guard Zip.checksum(content) == UInt32(item.sum) else { throw Problem.damaged }
            return content
        }
    }
}

private extension Data {
    /// Smallest byte first, as the format stores numbers.
    mutating func append(number: some FixedWidthInteger) { Swift.withUnsafeBytes(of: number.littleEndian) { append(contentsOf: $0) } }

    func part(_ size: Int, at place: Int) throws -> Data {
        guard place >= 0, size >= 0, place + size <= count else { throw Zip.Problem.damaged }
        return Data(self[place..<place + size])
    }

    func number(_ size: Int, at place: Int) throws -> Int { try part(size, at: place).reversed().reduce(0) { $0 << 8 | Int($1) } }
}
