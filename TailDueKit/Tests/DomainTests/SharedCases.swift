import Foundation

/// The same files will test the Android app, so the two can never disagree about a date.
enum SharedCases {
    static func read<Case: Decodable>(_ name: String, as type: Case.Type = Case.self) throws -> [Case] {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../shared/test-cases")
        return try JSONDecoder().decode([Case].self, from: Data(contentsOf: root.appending(path: name + ".json")))
    }
}

/// Repeats the same "random" run for a given seed.
struct Seeded: RandomNumberGenerator {
    private var state: UInt64
    init(_ seed: Int) { state = UInt64(seed) &* 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
