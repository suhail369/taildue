import Foundation

/// What a sticker says in small print. Nobody has to type it, and nothing depends on it: only the item and the day decide what is due.
public struct SmallPrint: Hashable, Codable, Sendable {
    /// The maker's name for what was given, such as the brand of a rabies vaccine.
    public var product: String
    /// As it was typed. It is never checked, because every maker writes them differently.
    public var batch: String

    public init(product: String = "", batch: String = "") { (self.product, self.batch) = (product, batch) }

    public var isEmpty: Bool { product.isEmpty && batch.isEmpty }

    /// Without spaces around what was typed.
    public var tidy: SmallPrint { SmallPrint(product: product.trimmed, batch: batch.trimmed) }
}

/// Of a dose that is recorded already, only the small print is filled in like this. Its date and photo are changed on the pet's page.
extension Dose: Fillable {
    public var tidy: Dose {
        var tidy = self
        tidy.smallPrint = smallPrint.tidy
        return tidy
    }
    /// Also without anything, which takes out what was typed by mistake.
    public var isComplete: Bool { true }
    public var save: [Records.Change] { [.saveDose(self)] }
    public var delete: [Records.Change]? { nil }
}
