import Foundation

/// A pet's name can have any sign in it. A file name cannot.
public enum FileName {
    /// Without signs that a phone or a computer refuses, and short enough for one in Hindi, where a letter takes three bytes.
    public static func part(_ words: String) -> String {
        // Not Apple's set of control characters: that one has the sign that joins letters in Hindi.
        let clean = words.unicodeScalars.map { sign in
            switch sign.properties.generalCategory {
            case .control, .lineSeparator, .paragraphSeparator: "-"
            default: "/\\:*?\"<>|".unicodeScalars.contains(sign) ? "-" : String(sign)
            }
        }.joined()
        var part = "", bytes = 0
        // A dot at the start hides the file.
        for letter in clean.trimmed.drop(while: { $0 == "." }) {
            bytes += letter.utf8.count
            if bytes > 120 { break }
            part.append(letter)
        }
        return part.trimmed.isEmpty ? "-" : part.trimmed
    }
}
