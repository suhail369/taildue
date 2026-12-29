import DesignSystem
import SwiftUI

struct OpenPrivacy: Hashable {}

/// Says only what the app really does. Change it together with anything that sends, asks for or stores something new,
/// and change `website/privacy.html` and `website/privacy-hi.html` in the same step.
struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text("Privacy").font(.screenTitle).accessibilityAddTraits(.isHeader)
                part("Your records stay on this phone", [
                    "There is no account and no server. Nothing you write down is sent to us.",
                    "There are no ads, and the app does not count or follow what you do.",
                ])
                part("What leaves the phone", [
                    "Only what you send yourself: a backup, a vaccination card, or a call, message or directions to a vet.",
                    "A city licence stays off the vaccination card unless you switch it on.",
                    "If the phone makes its own backup, for example to iCloud, your records are part of it.",
                ])
                part("Photos", [
                    "The app sees only the photos you choose or take in it. It keeps a copy without the place where the photo was taken.",
                    "The camera is on only while you take a photo or scan a page.",
                ])
                part("Contacts", [
                    "The app sees only the one contact you choose for a vet, never the whole address book.",
                ])
                part("What Apple tells us", [
                    "If the phone shares crash reports with app developers, Apple tells us where the app stopped. Your records are not part of it.",
                    "You decide this in the phone’s settings, under Privacy & Security.",
                ])
                part("If you restore a backup", [
                    "A copy of what was here before stays on this phone, so that you can undo it. It goes with the next restore.",
                ])
                part("If you delete the app", [
                    "Your records are deleted with it. Copies in a backup folder stay there.",
                ])
            }
            .page()
        }
        .background(Color.ground)
        .inlineTitle()
    }

    private func part(_ title: LocalizedStringKey, _ lines: [LocalizedStringKey]) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(title).font(.cardTitle).accessibilityAddTraits(.isHeader)
            ForEach(lines.indices, id: \.self) { Text(lines[$0]) }
        }
        .card()
    }
}
