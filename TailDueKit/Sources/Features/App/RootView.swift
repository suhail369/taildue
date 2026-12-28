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
            Tab("Pets", systemImage: "book.closed", value: AppModel.Place.pets) { PetsView().toastPlace() }
            Tab("Vets", systemImage: "stethoscope", value: AppModel.Place.vets) { VetsView().toastPlace() }
            Tab("Settings", systemImage: "gearshape", value: AppModel.Place.settings) { SettingsView().toastPlace() }
        }
    }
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

struct WelcomeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 0) {
            if !textSize.isAccessibilitySize { WelcomeArt().accessibilityHidden(true) }
            ViewThatFits(in: .vertical) {
                words
                ScrollView { words }
            }
            VStack(spacing: Space.s2) {
                Button("Start with one pet") { app.addPet() }.buttonStyle(.wide(.onDeep))
                Button("Restore a backup") { app.backup.page = .restore }.buttonStyle(.wide(.quietOnDeep))
            }
            .padding(Space.s5)
        }
        .foregroundStyle(Color.onDeep)
        .background(Color.inkDeep)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Your pet’s booklet, on your phone").font(.screenTitle)
            Text("Start with one pet and its newest vaccine. No account, and your records stay on your phone.")
        }
        // The picture above gives way. Without this the headline is cut off instead, where it needs a second line.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 600, alignment: .leading)
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s6)
    }
}

/// Labels stuck on a booklet page, one of them stamped.
private struct WelcomeArt: View {
    var body: some View {
        GeometryReader { space in
            let w = space.size.width, h = space.size.height
            ZStack(alignment: .topLeading) {
                block(.petRose, x: -0.05, y: 0.18, width: 0.4, height: 0.36, in: space.size)
                block(.petSky, x: 0.38, y: -0.08, width: 0.7, height: 0.46, in: space.size)
                block(.ink, x: -0.05, y: 0.58, width: 0.24, height: 0.6, in: space.size)
                block(.petSand, x: 0.22, y: 0.43, width: 0.85, height: 0.7, in: space.size)
                RoundedRectangle(cornerRadius: Radius.sm).fill(Color.paper)
                    .overlay {
                        Image(systemName: "checkmark")
                            .font(.system(size: h * 0.13, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.stamp)
                            .frame(width: w * 0.32, height: h * 0.22)
                            .overlay { RoundedRectangle(cornerRadius: 11).strokeBorder(Color.stamp, lineWidth: 5) }
                            .padding(5)
                            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.stamp, lineWidth: 2) }
                            .rotationEffect(.degrees(-7))
                    }
                    .frame(width: w * 0.54, height: h * 0.4)
                    .offset(x: w * 0.33, y: h * 0.52)
            }
        }
        .clipped()
        .ignoresSafeArea()
    }

    private func block(_ color: Color, x: Double, y: Double, width: Double, height: Double, in size: CGSize) -> some View {
        RoundedRectangle(cornerRadius: Radius.lg).fill(color)
            .frame(width: size.width * width, height: size.height * height)
            .offset(x: size.width * x, y: size.height * y)
    }
}
