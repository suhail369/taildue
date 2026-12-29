import DesignSystem
import Domain
import SwiftUI

struct VisitView: View {
    let model: VisitModel

    var body: some View {
        NavigationStack {
            ZStack {
                switch model.state.step {
                case .pets: VisitPetsStep(model: model)
                case .given: VisitGivenStep(model: model)
                case .next: VisitNextStep(model: model)
                case .record: VisitRecordStep(model: model)
                case .saved: VisitSavedView(model: model)
                }
            }
            .background(Color.ground)
            .inlineTitle()
            .toolbar { if model.state.step != .saved { buttons } }
        }
    }

    @ToolbarContentBuilder private var buttons: some ToolbarContent {
        if model.state.canGoBack {
            ToolbarItem(placement: .cancellationAction) { Button("Back", systemImage: "chevron.backward") { model.send(.back) } }
        }
        ToolbarItem(placement: .primaryAction) { Button("Close", systemImage: "xmark") { model.close() } }
    }
}

/// One question, its answers, and a button that says what is still missing.
struct VisitPage<Content: View>: View {
    let model: VisitModel
    let question: Text
    var help: Text?
    let action: Text
    @ViewBuilder let content: Content
    @State private var isAskingAboutPast = false

    var body: some View {
        ScrollViewReader { page in
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    if let progress = model.state.progress { StepBar(step: progress.step, of: progress.of) }
                    VStack(alignment: .leading, spacing: Space.s1) {
                        question.font(.question).accessibilityAddTraits(.isHeader)
                        help?.foregroundStyle(Color.textQuiet)
                    }
                    content
                }
                .page()
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: model.asking) { _, dose in if let dose { withAnimation { page.scrollTo(dose, anchor: .top) } } }
            // The keyboard takes half of the page.
            .onChange(of: model.typed) { old, new in if old == nil, new?.isEmpty == true { withAnimation { page.scrollTo(SmallPrintFields.place, anchor: .top) } } }
            // The calendar opens below the choices, often out of view.
            .onChange(of: model.openCalendar) { _, place in if let place { withAnimation { page.scrollTo(place, anchor: .bottom) } } }
            // The calendar hides the question after it, which is then easy to miss.
            .onChange(of: model.state.when) { _, when in if case .picked(_?) = when { withAnimation { page.scrollTo(VisitDayAndVet.next, anchor: .top) } } }
        }
        .bottomBar {
            if model.state.work == .failed { Text("Could not save. Nothing was recorded. Try again.").font(.detail).foregroundStyle(Color.overdue) }
            Button { if model.passed.isEmpty { model.send(.forward) } else { isAskingAboutPast = true } } label: { words ?? action }
                .buttonStyle(.wide())
                .disabled(words != nil || model.isSaving)
        }
        .alert(model.passed.count == 1 ? Text("This date has already passed") : Text("\(model.passed.count) next dates have already passed"), isPresented: $isAskingAboutPast, presenting: model.passed) { passed in
            Button(passed.count == 1 ? "Change the date" : "Change the dates", role: .cancel) { model.ask(passed.first?.id) }
            Button("Save as overdue") { model.send(.recordPassed(passed)) }
        } message: { passed in
            if passed.count == 1, let next = VisitMachine.draft(of: passed[0], in: model.state).nextDue { Text("Check \(next.long) against the booklet first.") } else { Text("Check them against the booklet first.") }
        }
    }

    /// Empty when the owner can go on.
    private var words: Text? {
        if model.isAddingPhoto && model.state.step != .pets { return Text("Adding the photo") }
        switch model.missing {
        case .pet: return Text("Choose a pet first")
        case .dose(let missing), .next(_, let missing): return AddMachine.Missing.dose(missing).text
        case .treatment(let pet): return Text("Choose what \(model.app.records.pets[pet]?.name ?? "") got")
        case .passed, nil: return nil
        }
    }
}

private extension VisitModel {
    var openCalendar: DayPicker.Place? {
        if let asking, case .picked? = doses.first(where: { $0.id == asking })?.next { return .next }
        if case .picked = state.when { return .given }
        return nil
    }
}

/// The same for every pet of the visit.
struct VisitDayAndVet: View {
    /// What comes after the day: the vet, or without any vet the next dates.
    static let next = "after the day"
    let model: VisitModel

    var body: some View {
        GivenField(question: Text("When was the visit?"), hint: Text("Tap the day of the visit."), when: model.state.when, allowsNotYet: false) { model.send(.when($0)) }
        if model.state.day != nil {
            GiverField(question: Text("Which vet did you see?"), vets: model.app.records.vetsByName, chosen: model.vet?.id) { model.send(.giver($0)) }.padding(.top, Space.s2).id(model.app.records.vets.isEmpty ? "" : Self.next)
        }
    }
}
