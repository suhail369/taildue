import DesignSystem
import Domain
import SwiftUI

struct AddView: View {
    let model: AddModel
    @Environment(\.dynamicTypeSize) private var textSize
    /// The height without the keyboard. The photo gives way to it, so the text field stays in view on a small phone too.
    @State private var room: CGFloat = 0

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
            .safeAreaInset(edge: .top, spacing: 0) {
                if let page = model.state.page, model.state.step != .saved, !textSize.isAccessibilitySize {
                    PagePanel(id: page, height: min(210, max(100, room - 200))).background(Color.ground, ignoresSafeAreaEdges: .top)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { room = $0 }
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
    @ViewBuilder let content: Content
    @State private var isAskingAboutPast = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ScrollViewReader { page in
            ScrollView {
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
                .page()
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
            // The warning stands below the calendar, where the button would hide it.
            .onChange(of: model.isMissed) { _, isMissed in
                if isMissed { withAnimation { page.scrollTo(PassedNote.place, anchor: .bottom) } }
            }
        }
        .bottomBar {
            if model.state.work == .failed {
                Text("Could not save. Nothing was recorded. Try again.").font(.detail).foregroundStyle(Color.overdue)
            }
            Button { if model.isMissed { isAskingAboutPast = true } else { model.send(.forward) } } label: { model.missing.flatMap(\.text) ?? action }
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
