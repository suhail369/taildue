import DesignSystem
import Domain
import SwiftUI

/// Shows the real pages before they are sent, so the owner knows what somebody else will see.
struct CardShareSheet: View {
    let model: CardModel
    @Environment(\.dismiss) private var dismiss
    @State private var large: LargePicture?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text("Share as PDF").font(.question).accessibilityAddTraits(.isHeader)
                    CardPages(pdf: model.share.pdf, isOld: !model.share.canShare) { large = $0 }
                    switches
                    if model.share.work == .failed { WarningNote(Text("The PDF could not be made. Free up some space, then try again.")) }
                }
                .page()
            }
            .background(Color.ground)
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .primaryAction) { Button("Close", systemImage: "xmark") { dismiss() } } }
            .bottomBar { button }
        }
        .task { if model.share.pdf == nil { model.send(.opened) } }
        .sheet(item: Binding(get: { if case .handing(let url) = model.share.work { ReadyFile(url: url) } else { nil } }, set: { if $0 == nil { model.send(.handedOver) } })) { ShareSheet($0.url) }
        .cover($large) { LargePictureView(picture: $0) }
    }

    @ViewBuilder private var button: some View {
        if model.share.work == .failed, !model.share.canShare {
            Button("Try again") { model.send(.opened) }.buttonStyle(.wide())
        } else {
            Button { model.send(.share) } label: { model.share.canShare ? Text("Share PDF") : Text("Making the PDF") }
                .buttonStyle(.wide())
                .disabled(!model.share.canShare)
        }
    }

    @ViewBuilder private var switches: some View {
        let photos = model.whole?.photos.flatMap(\.lines) ?? [], hasPhone = model.whole?.vet?.phone != nil, hasLicence = model.whole?.lines.contains(where: \.item.isLicence) == true
        // The photo of the licence counts only while the licence itself is on.
        let hasPhotos = photos.contains { !$0.item.isLicence || model.share.extras.licence }
        if hasPhotos || hasPhone || hasLicence {
            VStack(spacing: 0) {
                if hasPhone { SwitchRow(Text("Vet’s phone number"), detail: Text("It may be a personal mobile, so this is off again next time."), isOn: extra(\.vetPhone)) }
                if hasPhone, hasLicence { Divider().overlay(Color.line) }
                if hasLicence {
                    SwitchRow(Text("City licence"), detail: photos.contains(where: \.item.isLicence) ? Text("Its photo may show your address, so this is off again next time.") : Text("This is off again next time."), isOn: extra(\.licence))
                }
                // Last, because it can appear when the licence is switched on, and then no other switch may move under the finger.
                if hasPhotos {
                    if hasPhone || hasLicence { Divider().overlay(Color.line) }
                    SwitchRow(Text("Photos"), isOn: extra(\.photos))
                }
            }
            .rowsCard()
        }
    }

    private func extra(_ field: WritableKeyPath<VaccineCard.Extras, Bool>) -> Binding<Bool> {
        Binding(get: { model.share.extras[keyPath: field] }, set: {
            var extras = model.share.extras
            extras[keyPath: field] = $0
            model.send(.changed(extras))
        })
    }

    private struct ReadyFile: Identifiable {
        let url: URL
        var id: URL { url }
    }
}
