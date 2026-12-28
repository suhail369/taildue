import Domain
import Foundation
import Testing

struct PetTintTests {
    /// 17 steps of red, green and blue: 4,913 colours an owner could mix.
    @Test func textIsReadableOnEveryColour() {
        for red in stride(from: 0, through: 255, by: 15.9375) {
            for green in stride(from: 0, through: 255, by: 15.9375) {
                for blue in stride(from: 0, through: 255, by: 15.9375) {
                    let color = OwnColor(red: UInt8(red), green: UInt8(green), blue: UInt8(blue))
                    #expect(color.contrast(withWhiteText: color.needsWhiteText) >= 4.5, "\(color.hex)")
                }
            }
        }
    }

    @Test func coloursSurviveBeingStored() {
        for tint in PetTint.ready + [.own(OwnColor(red: 0, green: 10, blue: 255))] { #expect(PetTint(text: tint.text) == tint) }
        #expect(OwnColor.mixed(red: 1.3, green: -0.2, blue: 0.5).hex == "#FF0080", "a wide colour is brought back to the nearest one")
        #expect(PetTint(text: "#12") == nil && PetTint(text: "beige") == nil && PetTint(text: "#+12345") == nil)
    }
}
