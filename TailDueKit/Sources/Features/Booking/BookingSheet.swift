import DesignSystem
import Domain
import SwiftUI

/// What a reminder opens, and what a tap on something due opens: the next step, and the questions after it.
struct BookingSheet: View {
    let model: BookingModel
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack {
            ZStack {
                switch model.state.step {
                case .overview: Overview(model: model)
                case .asking: DidYouBookIt(model: model)
                case .choosing(let goal): Choosing(model: model, goal: goal)
                case .day: VisitDay(model: model)
                }
            }
            .background(Color.ground)
            .inlineTitle()
            .toolbar {
                if model.state.canGoBack { ToolbarItem(placement: .cancellationAction) { Button("Back", systemImage: "chevron.backward") { model.send(.back) } } }
                ToolbarItem(placement: .primaryAction) { Button("Close", systemImage: "xmark") { app.booking = nil } }
            }
        }
        .presentationDetents([.large])
        // Everything it was about can be recorded or deleted meanwhile.
        .onChange(of: model.entries.isEmpty) { _, isEmpty in if isEmpty { app.booking = nil } }
    }
}

/// One question and what the owner can answer.
private struct BookingPage<Content: View, Bar: View>: View {
    let model: BookingModel
    let title: Text
    var help: Text?
    @ViewBuilder let content: Content
    @ViewBuilder let bar: Bar

    var body: some View {
        if Bar.self == EmptyView.self && model.state.work != .failed { page } else {
            page.bottomBar {
                if model.state.work == .failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) }
                bar
            }
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    title.font(.question).accessibilityAddTraits(.isHeader)
                    help?.foregroundStyle(Color.textQuiet)
                }
                content
            }
            .page()
        }
    }
}

private struct Overview: View {
    let model: BookingModel

    var body: some View {
        let entries = model.entries
        BookingPage(model: model, title: entries.count == 1 ? Text(verbatim: entries[0].pet.name) : Text("What is due")) {
            ForEach(entries) { DueCard(entry: $0, model: model) }
        } bar: {}
    }
}

private struct DidYouBookIt: View {
    let model: BookingModel
    @Environment(AppModel.self) private var app

    var body: some View {
        let entry = model.chosen.first, vet = entry.flatMap { app.records.usualVet(of: $0.pet) }
        BookingPage(model: model, title: Text("Did you book it?"), help: entry.map { Text("\($0.item.title) for \($0.pet.name)") }) {
            if let vet, let phone = vet.call {
                VStack(alignment: .leading, spacing: Space.s2) {
                    if model.state.call == .notPossible { Text("This device cannot start a call. You can call from another phone.").font(.detail) }
                    Labelled(badge: VetMark()) {
                        Text(verbatim: vet.title).font(.rowTitle)
                        Text(verbatim: phone.number).font(.detail).foregroundStyle(Color.textQuiet).textSelection(.enabled)
                    }
                    if model.state.call != .notPossible, let entry { Button("Call again", systemImage: "phone.fill") { model.send(.call(entry.id)) }.buttonStyle(.chip()) }
                }
                .card()
            }
            VStack(spacing: Space.s2) {
                answer(Text("Yes, pick the date"), detail: nil, .booked)
                answer(Text("No answer"), detail: app.permission == .on ? Text("Remind me tomorrow at \(app.usualHour)") : Text("It stays on the list. Reminders are off."), .noAnswer)
                answer(Text("Not yet"), detail: Text("Nothing changes"), .notYet)
            }
        } bar: {}
    }

    private func answer(_ title: Text, detail: Text?, _ event: BookingMachine.Event) -> some View {
        Button { model.send(event) } label: {
            VStack(alignment: .leading, spacing: 2) {
                title.font(.rowTitle)
                detail?.font(.detail)
            }
            .padding(.horizontal, Space.s2)
        }
        .buttonStyle(.tile(isOn: false, alignment: .leading))
    }
}

private struct Choosing: View {
    let model: BookingModel
    let goal: BookingMachine.Goal

    var body: some View {
        BookingPage(model: model, title: goal == .record ? Text("What was given?") : Text("What is booked?"), help: Text("Tick only what this is about. The rest stays due.")) {
            VStack(spacing: Space.s2) {
                ForEach(model.entries) { entry in
                    TickRow(isOn: model.state.chosen.contains(entry.id)) { model.send(.tick(entry.id)) } label: {
                        Labelled(badge: PetFace(entry.pet)) {
                            Text(verbatim: entry.item.title).font(.rowTitle)
                            Text(verbatim: entry.pet.name).font(.detail).foregroundStyle(Color.textQuiet)
                            DueTags(entry: entry)
                        }
                    }
                }
            }
        } bar: {
            Button(model.state.chosen.isEmpty ? "Tick at least one" : "Next") { model.send(.go) }.buttonStyle(.wide()).disabled(model.state.chosen.isEmpty)
        }
    }
}

private struct VisitDay: View {
    let model: BookingModel
    @Environment(AppModel.self) private var app

    var body: some View {
        BookingPage(model: model, title: Text("When is the visit?"), help: about) {
            DayPicker(day: model.state.day, start: app.today, range: app.today...app.today.adding(months: 24), zone: app.clock.timeZone()) { model.send(.day($0)) }
            (model.state.day.map { Text($0.long) } ?? Text("Tap the day of the visit.")).font(.detail).foregroundStyle(Color.textQuiet)
            if app.permission == .on { reminders?.font(.detail).foregroundStyle(Color.textQuiet) }
        } bar: {
            Button(model.state.day == nil ? "Choose the date" : "Save the visit") { model.send(.save) }.buttonStyle(.wide()).disabled(model.state.day == nil)
        }
    }

    /// Booked for today or tomorrow, a reminder may be too late already.
    private var reminders: Text? {
        switch model.state.day.map({ ReminderPlan.days(ofVisit: $0, earliest: app.firstReminderDay).count }) {
        case 0?: nil
        case 1?: Text("You get a reminder on the morning of the visit.")
        default: Text("You get a reminder the day before and on the morning of the visit.")
        }
    }

    private var about: Text { Text(verbatim: model.chosen.map { String(localized: "\($0.item.title) for \($0.pet.name)") }.formatted(.list(type: .and))) }
}
