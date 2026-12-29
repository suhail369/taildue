import DesignSystem
import Domain
import SwiftUI

/// Call, Message and Directions. Only what the saved details allow, so nothing is greyed out.
struct ReachVet: View {
    let vet: Vet
    @State private var refused: Refused?
    @Environment(\.dynamicTypeSize) private var textSize
    /// The symbols differ in height, the tiles should not.
    @ScaledMetric(relativeTo: .title3) private var iconHeight = Space.s6

    private struct Refused { let title: LocalizedStringKey, detail: String }

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s2))
        layout {
            if let phone = vet.call, let number = phone.dial {
                button("Call", "phone.fill", .tileGreen) { if !(await PhoneApps.call(number)) { refused = Refused(title: "This device cannot start a call", detail: phone.number) } }
            }
            if let phone = vet.message, let number = phone.dial {
                button("Message", "message.fill", .petSky) { if !(await PhoneApps.message(number)) { refused = Refused(title: "This device cannot send a message", detail: phone.number) } }
            }
            if let address = vet.addresses.first {
                button("Directions", "arrow.triangle.turn.up.right.diamond.fill", .tileYellow) { if !(await PhoneApps.directions(to: address)) { refused = Refused(title: "This address did not open in Maps", detail: address) } }
            }
        }
        .alert(refused?.title ?? "", isPresented: Binding { refused != nil } set: { if !$0 { refused = nil } }) {} message: { Text(verbatim: refused?.detail ?? "") }
    }

    private func button(_ title: LocalizedStringKey, _ symbol: String, _ fill: Color, action: @escaping () async -> Void) -> some View {
        Button { Task { await action() } } label: {
            VStack(spacing: Space.s1) {
                Image(systemName: symbol).font(.title3).frame(height: iconHeight).accessibilityHidden(true)
                Text(title)
            }
        }
        .buttonStyle(.tile(isOn: false, fill: fill))
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Every number can be tapped to call it.
struct VetDetails: View {
    let vet: Vet
    @State private var refused: String?

    var body: some View {
        if !(vet.phones.isEmpty && vet.addresses.isEmpty && vet.email.isEmpty && vet.note.isEmpty) {
            VStack(alignment: .leading, spacing: Space.s4) {
                ForEach(vet.phones.indices, id: \.self) { index in
                    let phone = vet.phones[index]
                    fact(phone.label.isEmpty ? Text("Phone") : Text("Phone, \(phone.label)"), phone.number, isNumber: true, open: phone.dial.map { number in { await PhoneApps.call(number) } })
                }
                ForEach(vet.addresses, id: \.self) { address in fact(Text("Address"), address, open: { await PhoneApps.directions(to: address) }) }
                if !vet.email.isEmpty { fact(Text("Email"), vet.email, open: { await PhoneApps.write(to: vet.email) }) }
                if !vet.note.isEmpty { fact(Text("Note"), vet.note, open: nil) }
            }
            .card()
            .alert("This did not open on your phone", isPresented: Binding { refused != nil } set: { if !$0 { refused = nil } }) {} message: { Text(verbatim: refused ?? "") }
        }
    }

    @ViewBuilder private func fact(_ name: Text, _ value: String, isNumber: Bool = false, open: (() async -> Bool)?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            name.font(.detail).foregroundStyle(Color.textQuiet)
            if let open {
                Button { Task { if !(await open()) { refused = value } } } label: {
                    Text(verbatim: value).foregroundStyle(Color.ink).multilineTextAlignment(.leading)
                        // A number broken over two lines is hard to read out.
                        .lineLimit(isNumber ? 1 : nil).minimumScaleFactor(isNumber ? 0.5 : 1)
                        .frame(maxWidth: .infinity, minHeight: 32, alignment: .topLeading).contentShape(.rect)
                }
                .buttonStyle(.plain)
            } else { Text(verbatim: value).textSelection(.enabled) }
        }
        .accessibilityElement(children: .combine)
    }
}
