import DesignSystem
import Domain
import SwiftUI

extension VaccineCard {
    var color: PetColor { pet.archived == nil ? pet.tint.color : .ready(.petSlate) }

    /// With its day, because a PDF is read long after it was made.
    var ageText: Text? { age.map { Text("Age on \(made.long): \($0.words)") } }

    /// Such as "Bruno vaccination card 2026-12-28".
    var fileName: String { String(spoken: "\(FileName.part(pet.name)) vaccination card \(made.iso)") }
}

extension VaccineCard.Line {
    var givenText: Text { dose.map { Text("Given \($0.given.short)") } ?? Text("Not given yet") }

    var nextText: Text? {
        switch next {
        case .due(let day) where item.isLicence: Text("Runs out \(day.short)")
        case .wasDue(let day) where item.isLicence: Text("Ran out \(day.short)")
        case .due(let day): Text("Next due \(day.short)")
        case .wasDue(let day): Text("Was due \(day.short)")
        case .notEntered: Text("No next date entered")
        case nil: nil
        }
    }

    /// Below its photo.
    var photoText: Text? { item.isLicence ? nextText : givenText }
}

extension Pet {
    /// What the pet is, for somebody who does not know it: "Dog, Labrador, male".
    var identity: Text {
        // "Another animal, ferret" would say less than "ferret".
        let what = breed.isEmpty ? Text(kind.name) : kind == .other ? Text(verbatim: breed) : Text("\(Text(kind.name)), \(breed)")
        return switch sex {
        case .female: Text("\(what), female")
        case .male: Text("\(what), male")
        case nil: what
        }
    }
}

extension Allergy.Level {
    var name: Text { self == .serious ? Text("Serious") : Text("Mild") }
}
