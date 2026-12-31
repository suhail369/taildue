import DesignSystem
import Domain
import SwiftUI

public struct RootView: View {
    @State private var app: AppModel
    @Environment(\.scenePhase) private var scenePhase

    public init(app: AppModel) {
        _app = State(initialValue: app)
        Titles.useRoundedLetters()
    }

    public var body: some View {
        ZStack {
            Color.ground.ignoresSafeArea()
            switch app.phase {
            case .loading: EmptyView()
            case .failed: LoadFailedView()
            case .ready: if app.records.pets.isEmpty { WelcomeView() } else { tabs }
            }
        }
        .tint(.ink)
        .foregroundStyle(Color.text)
        .cover($app.adding, closed: app.screenClosed) { AddView(model: $0).tint(.ink).foregroundStyle(Color.text) }
        .cover($app.visit, closed: app.screenClosed) { VisitView(model: $0).tint(.ink).foregroundStyle(Color.text) }
        .cover(Bindable(app.backup).page, closed: app.screenClosed) { BackupPages(page: $0).tint(.ink).foregroundStyle(Color.text) }
        .sheet(item: $app.booking, onDismiss: app.screenClosed) { BookingSheet(model: $0).tint(.ink).foregroundStyle(Color.text) }
        .sheet(item: $app.licence, onDismiss: app.screenClosed) { LicenceForm(model: $0).tint(.ink).foregroundStyle(Color.text) }
        .environment(app)
        .environment(\.locale, Speech.now.locale)
        .wholeApp(looks: app.settings.appearance?.scheme)
        .task { await app.open() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await app.refresh() } }
            if phase == .background { app.backup.copyIfNeeded() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in Task { await app.refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange).receive(on: RunLoop.main)) { _ in Task { await app.refresh() } }
    }

    private var tabs: some View {
        TabView(selection: Bindable(app).place) {
            Tab("Due", systemImage: "checklist", value: AppModel.Place.due) { DueView().toastPlace() }
            Tab("Pets", systemImage: "pawprint", value: AppModel.Place.pets) { PetsView().toastPlace() }
            Tab("Vets", systemImage: "stethoscope", value: AppModel.Place.vets) { VetsView().toastPlace() }
            Tab("Settings", systemImage: "gearshape", value: AppModel.Place.settings) { SettingsView().toastPlace() }
        }
    }
}

private extension Appearance {
    var scheme: ColorScheme { self == .dark ? .dark : .light }
}

struct LoadFailedView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text("TailDue could not open your records").font(.question)
                Text("Nothing was changed or deleted. This can happen when the phone has no free space. Free up some space, then try again.")
            }
            .page()
        }
        .bottomBar { Button("Try again") { Task { await app.open() } }.buttonStyle(.wide()) }
    }
}
