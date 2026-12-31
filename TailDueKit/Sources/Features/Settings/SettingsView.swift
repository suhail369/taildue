import DesignSystem
import Domain
import SwiftUI

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ReminderCard()
                    TripLimitCard()
                    WeightUnitCard()
                    AppearanceCard()
                    LanguageCard()
                    BackupRow()
                    PrivacyRow()
                    About().padding(.top, Space.s2)
                }
                .page()
            }
            .background(Color.ground)
            .pageTitle("Settings")
            .navigationDestination(for: OpenPrivacy.self) { _ in PrivacyView() }
        }
    }
}

private struct TripLimitCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            CardHead("One trip for several pets", "car.fill", on: .petSky, detail: "The due list says when pets are due this close together. It shows the dates and never suggests moving one.")
            Choices(TripLimit.allCases, chosen: app.settings.trip, narrowest: 68) { limit in
                if let days = limit.days { Text("\(days) days") } else { Text("Off") }
            } choose: { limit in app.change { $0.trip = limit } }
        }
        .card()
    }
}

private struct WeightUnitCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            CardHead("Weights", "scalemass.fill", on: .tileGreen, detail: WeightUnit.ofThisPhone == .kg ? "Automatic follows the phone’s region, which uses kilograms. Weights you added before are shown in the same unit."
                : "Automatic follows the phone’s region, which uses pounds. Weights you added before are shown in the same unit.")
            Choices([nil] + WeightUnit.allCases, chosen: app.settings.unit, narrowest: 98) { unit in
                switch unit {
                case .kg?: Text("Kilograms")
                case .lb?: Text("Pounds")
                case nil: Text("Automatic")
                }
            } choose: { unit in app.change { $0.unit = unit } }
        }
        .card()
    }
}

private struct AppearanceCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            CardHead("Appearance", "circle.lefthalf.filled", on: .petSand, detail: "Automatic matches the phone. Choosing one here changes only TailDue, not the phone.")
            Choices([nil] + Appearance.allCases, chosen: app.settings.appearance, narrowest: 98) { appearance in
                switch appearance {
                case .light?: Text("Light")
                case .dark?: Text("Dark")
                case nil: Text("Automatic")
                }
            } choose: { appearance in app.change { $0.appearance = appearance } }
        }
        .card()
    }
}

private struct LanguageCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            CardHead("Language", "globe", on: .petLilac, detail: "Automatic follows the phone. Choosing one here changes only TailDue, not the phone.")
            Choices([nil] + AppLanguage.allCases, chosen: app.language, narrowest: 98) { language in
                // Each by its own name, so an owner who cannot read the one in use still finds theirs.
                switch language {
                case .english?: Text(verbatim: "English")
                case .hindi?: Text(verbatim: "हिन्दी")
                case nil: Text("Automatic")
                }
            } choose: { app.speak($0) }
        }
        .card()
    }
}

private struct BackupRow: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let copies = app.backup.copies
        Button { app.backup.page = .overview } label: {
            Opening {
                Labelled(badge: SymbolBadge("folder.fill", on: .tilePink)) {
                    Text("Backup").font(.rowTitle)
                    if copies.folder == nil {
                        Text("Your records are only on this phone").font(.detail).foregroundStyle(Color.textQuiet)
                    } else if copies.trouble != nil, !copies.isSaving {
                        StatusTag(Text("The last copy was not saved"), icon: "exclamationmark.circle", tone: .overdue)
                    } else {
                        copies.status.font(.detail).foregroundStyle(Color.textQuiet)
                    }
                }
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}

private struct PrivacyRow: View {
    var body: some View {
        NavigationLink(value: OpenPrivacy()) {
            Opening {
                Labelled(badge: SymbolBadge("hand.raised.fill", on: .petSlate)) {
                    Text("Privacy").font(.rowTitle)
                    Text("What stays on the phone, and what leaves it").font(.detail).foregroundStyle(Color.textQuiet)
                }
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}

private struct About: View {
    private var version: String? { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text("TailDue records and reminds. It does not give veterinary advice.")
            if let version { Text("Version \(version)") }
        }
        .font(.detail)
        .foregroundStyle(Color.textQuiet)
    }
}

// MARK: Shared by the cards

struct CardHead: View {
    let title: LocalizedStringKey
    let symbol: String
    let fill: Color
    let detail: LocalizedStringKey

    init(_ title: LocalizedStringKey, _ symbol: String, on fill: Color, detail: LocalizedStringKey) { (self.title, self.symbol, self.fill, self.detail) = (title, symbol, fill, detail) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            IconTitle(Text(title), symbol, on: fill)
            Text(detail).font(.detail).foregroundStyle(Color.textQuiet)
        }
    }
}

/// One of a few. A choice counts at once, so there is no button to save it.
struct Choices<Value: Hashable>: View {
    let values: [Value]
    let chosen: Value
    let narrowest: CGFloat
    let title: (Value) -> Text
    let choose: (Value) -> Void

    init(_ values: [Value], chosen: Value, narrowest: CGFloat, title: @escaping (Value) -> Text, choose: @escaping (Value) -> Void) {
        (self.values, self.chosen, self.narrowest, self.title, self.choose) = (values, chosen, narrowest, title, choose)
    }

    var body: some View {
        TileGrid(narrowest: narrowest) {
            ForEach(values, id: \.self) { value in
                Button { choose(value) } label: { title(value) }
                    .buttonStyle(.tile(isOn: value == chosen))
                    .accessibilityAddTraits(value == chosen ? .isSelected : [])
            }
        }
    }
}
