import DesignSystem
import Domain
import SwiftUI

struct AddView: View {
    let model: AddModel

    var body: some View {
        NavigationStack {
            // Not a Group: that would give every step a photo of its own.
            ZStack {
                switch model.state.step {
                case .pet: PetStepView(model: model)
                case .sticker: StickerStepView(model: model)
                case .next: NextStepView(model: model)
                case .record: RecordStepView(model: model)
                case .saved: SavedView(model: model)
                }
            }
            // Outside the steps, so it stays zoomed in on the same sticker from one question to the next.
            .modifier(PageAbove(id: model.state.step == .saved ? nil : model.state.page))
            .photoChoice(for: model, isChange: true)
            .background(Color.ground)
            .inlineTitle()
            .toolbar { if model.state.step != .saved { buttons } }
        }
    }

    @ToolbarContentBuilder private var buttons: some ToolbarContent {
        if model.state.canGoBack {
            ToolbarItem(placement: .cancellationAction) {
                Button("Back", systemImage: "chevron.backward") { model.send(.back) }
            }
        }
        if model.state.page != nil, model.state.step != .saved {
            // Up here it covers nothing the owner wants to read.
            ToolbarItem(placement: .principal) { Button("Change photo") { model.isChoosingPhoto = true }.buttonStyle(.chip()) }
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Close", systemImage: "xmark") { model.close() }
        }
    }
}

extension View {
    /// On the button that offers the first photo, so what opens points at it. "Change photo" stands in the bar at the top and opens from the page.
    func photoChoice(for model: AddModel, isChange: Bool = false) -> some View {
        photoChoice(isOpen: Binding { model.isChoosingPhoto && (model.state.page != nil) == isChange } set: { model.isChoosingPhoto = $0 },
                    for: model.state.petID, current: model.state.page, limit: model.state.step == .sticker ? PhotoChoice.most : 1, adder: model.pages) { model.send(.page($0)) }
    }
}

/// One question, its answers, and a button that says what is still missing.
struct StepPage<Content: View>: View {
    let model: AddModel
    let question: Text
    var help: Text?
    let action: Text
    var symbol: String?
    /// The pet above the page. A booklet photo takes its place, and with very large text the questions come first.
    var pet = ParkPet.Place.holding
    /// The place of the field that is being typed in.
    var typing: String?
    @ViewBuilder let content: Content
    @State private var isAskingAboutPast = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ScrollViewReader { page in
            ScrollView {
                if model.state.page == nil, !textSize.isAccessibilitySize {
                    let state = model.state, color = state.tint.color
                    // While the pet itself is being added, it stands in its own colour.
                    ParkPage(sky: state.step == .pet ? .of(color) : .day, picture: model.app.photos.picture(kind: state.kind, photo: state.photo.photo), color: color, place: pet) { questions }
                } else { questions.page() }
            }
            .scrollDismissesKeyboard(.interactively)
            // The calendar opens below the choices, often out of view.
            .onChange(of: model.state.dose.openCalendar) { _, place in
                if let place { withAnimation { page.scrollTo(place, anchor: .bottom) } }
            }
            // The calendar also hides the next-date question. Without this it is easy to save without an answer.
            .onChange(of: model.state.dose.when) { _, when in
                if case .picked(_?) = when, model.state.dose.nextDue == nil {
                    withAnimation { page.scrollTo(RecordStepView.nextQuestion, anchor: .top) }
                }
            }
            // By itself the page only makes room for the letters, and the button covers the rest of the field.
            .onChange(of: typing) { _, place in
                if let place { withAnimation { page.scrollTo(place, anchor: UnitPoint(x: 0.5, y: 0.2)) } }
            }
            // The keyboard takes half of the page.
            .onChange(of: model.state.dose.smallPrint == nil) { _, isClosed in
                if !isClosed { withAnimation { page.scrollTo(SmallPrintFields.place, anchor: .top) } }
            }
            // The warning stands below the calendar, where the button would hide it.
            .onChange(of: model.isMissed) { _, isMissed in
                if isMissed { withAnimation { page.scrollTo(PassedNote.place, anchor: .bottom) } }
            }
        }
        .bottomBar {
            if model.state.work == .failed {
                Text("Could not save. Nothing was recorded. Try again.").font(.detail).foregroundStyle(Color.overdue)
            }
            Button { if model.isMissed { isAskingAboutPast = true } else { model.send(.forward) } } label: {
                if let missing = model.missing.flatMap(\.text) { missing } else if let symbol { Label { action } icon: { Image(systemName: symbol) } } else { action }
            }
                .buttonStyle(.wide())
                .disabled((model.missing != nil && !model.isMissed) || model.isSaving)
        }
        .alert("This date has already passed", isPresented: $isAskingAboutPast, presenting: model.state.dose.nextDue) { next in
            Button("Change the date", role: .cancel) {}
            Button("Save as overdue") { model.send(.recordMissed(next)) }
        } message: { next in
            // Short, because with very large text a longer one has to be scrolled.
            Text("Check \(next.long) against the booklet first.")
        }
    }

    private var questions: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if let progress = model.state.progress { StepBar(step: progress.step, of: progress.of) }
            VStack(alignment: .leading, spacing: Space.s1) {
                question.font(.question).accessibilityAddTraits(.isHeader)
                help?.foregroundStyle(Color.textQuiet)
            }
            if let page = model.state.page, textSize.isAccessibilitySize { PagePanel(id: page, height: 210).clipShape(.rect(cornerRadius: Radius.md)) }
            AdderNote(state: model.pages.state)
            content
        }
    }
}

private extension DoseDraft {
    var openCalendar: DayPicker.Place? {
        if case .picked = next { return .next }
        if case .picked = when { return .given }
        return nil
    }
}

extension AddMachine.Missing {
    /// Empty when the owner can go on after a question.
    var text: Text? {
        switch self {
        case .name, .itemName: Text("Type a name first")
        case .kind: Text("Choose the animal")
        case .photo: Text("Adding the photo")
        case .item: Text("Choose what was given")
        case .dose(.when): Text("Choose the date")
        case .dose(.date), .dose(.nextDate): Text("Set the date first")
        case .dose(.dateInFuture): Text("This date is in the future")
        case .dose(.nextTooEarly): Text("The next date is too early")
        case .dose(.nextInPast): nil
        }
    }
}
