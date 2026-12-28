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
        let hasPhotos = model.whole?.photos.isEmpty == false, hasPhone = model.whole?.vet?.phone != nil
        if hasPhotos || hasPhone {
            VStack(spacing: 0) {
                if hasPhotos { SwitchRow(Text("Sticker photos"), isOn: extra(\.photos)) }
                if hasPhotos, hasPhone { Divider().overlay(Color.line) }
                if hasPhone { SwitchRow(Text("Vet’s phone number"), detail: Text("It may be a personal mobile, so this is off again next time."), isOn: extra(\.vetPhone)) }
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
