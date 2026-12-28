import DesignSystem
import Domain
import SwiftUI

/// Opens a vet's page from the list of vets or from a pet.
struct OpenVet: Hashable { let id: UUID }

struct VetsView: View {
    @Environment(AppModel.self) private var app
    @State private var path: [OpenVet] = []
    @State private var form: VetModel?

    var body: some View {
        let vets = app.records.vetsByName
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s3) {
                    if vets.isEmpty { empty } else {
                        ForEach(vets) { VetRow(vet: $0) }
                        Button("Add a vet", systemImage: "plus", action: add).buttonStyle(.wide(.quiet))
                    }
                }
                .page()
            }
            .background(Color.ground)
            .navigationTitle("Vets")
            .navigationDestination(for: OpenVet.self) { VetView(id: $0.id) }
        }
        .vetSheet($form)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VetMark()
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("No vets yet").font(.cardTitle)
                Text("Save a vet once and link every pet. A reminder can then call them in one tap.").foregroundStyle(Color.textQuiet)
            }
            Button("Add a vet", systemImage: "plus", action: add).buttonStyle(.wide())
        }
        .card()
    }

    private func add() { form = VetModel(VetMachine.new(id: app.clock.newID()), app: app) { path = [OpenVet(id: $0)] } }
}

private struct VetRow: View {
    let vet: Vet
    @Environment(AppModel.self) private var app

    var body: some View {
        let pets = app.records.pets(of: vet.id).map(\.name)
        Beside {
            NavigationLink(value: OpenVet(id: vet.id)) {
                VetLabel(vet: vet) {
                    (pets.isEmpty ? Text("Not linked to a pet") : Text(verbatim: pets.formatted(.list(type: .and)))).font(.detail).foregroundStyle(Color.textQuiet)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            CallChip(vet: vet)
        }
        .card()
    }
}

/// Calls at once. Only "Call to book" on something due asks afterwards whether it was booked.
struct CallChip: View {
    let vet: Vet
    @State private var isRefused = false

    var body: some View {
        if let phone = vet.call, let number = phone.dial {
            Button("Call") { Task { isRefused = !(await PhoneApps.call(number)) } }
                .buttonStyle(.chip())
                .fixedSize()
                .accessibilityLabel(Text("Call \(vet.title)"))
                .alert("This device cannot start a call", isPresented: $isRefused) {} message: { Text(verbatim: phone.number) }
        }
    }
}
