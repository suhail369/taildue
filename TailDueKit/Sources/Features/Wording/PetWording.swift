import DesignSystem
import Domain
import SwiftUI

extension Pet {
    /// The animal before the name, where there is no room for a picture.
    var label: String { "\(kind.emoji) \(name)" }
}

extension Pet.Kind {
    var name: LocalizedStringKey {
        switch self {
        case .dog: "Dog"
        case .cat: "Cat"
        case .rabbit: "Rabbit"
        case .hamster: "Hamster"
        case .bird: "Bird"
        case .fish: "Fish"
        case .turtle: "Turtle"
        case .mouse: "Mouse"
        case .lizard: "Lizard"
        case .snake: "Snake"
        case .horse: "Horse"
        case .cow: "Cow"
        case .goat: "Goat"
        case .sheep: "Sheep"
        case .pig: "Pig"
        case .chicken: "Chicken"
        case .duck: "Duck"
        case .other: "Another animal"
        }
    }

    var picture: PetPicture {
        switch self {
        case .dog: .drawing(.dog)
        case .cat: .drawing(.cat)
        case .other: .paw
        default: .emoji(emoji)
        }
    }

    /// For names in plain text, such as in a reminder.
    var emoji: String {
        switch self {
        case .dog: "🐶"
        case .cat: "🐱"
        case .rabbit: "🐰"
        case .hamster: "🐹"
        case .bird: "🦜"
        case .fish: "🐠"
        case .turtle: "🐢"
        case .mouse: "🐭"
        case .lizard: "🦎"
        case .snake: "🐍"
        case .horse: "🐴"
        case .cow: "🐮"
        case .goat: "🐐"
        case .sheep: "🐑"
        case .pig: "🐷"
        case .chicken: "🐔"
        case .duck: "🦆"
        case .other: "🐾"
        }
    }
}

extension PetTint {
    var color: PetColor {
        switch self {
        case .sky: .ready(.petSky)
        case .lilac: .ready(.petLilac)
        case .rose: .ready(.petRose)
        case .sand: .ready(.petSand)
        case .slate: .ready(.petSlate)
        case .own(let own): .own(red: own.red, green: own.green, blue: own.blue, whiteText: own.needsWhiteText)
        }
    }

    var name: Text {
        switch self {
        case .sky: Text("Blue")
        case .lilac: Text("Purple")
        case .rose: Text("Pink")
        case .sand: Text("Sand")
        case .slate: Text("Grey")
        case .own: Text("Own colour")
        }
    }
}
