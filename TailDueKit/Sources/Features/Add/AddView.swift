import DesignSystem
import Domain
import SwiftUI

struct AddView: View {
    let model: AddModel

    var body: some View {
        NavigationStack {
            Group {
                switch model.state.step {
                case .pet: PetStepView(model: model)
                case .sticker: StickerStepView(model: model)
                case .next: NextStepView(model: model)
                case .record: RecordStepView(model: model)
                case .saved: SavedView(model: model)
                }
            }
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
        ToolbarItem(placement: .primaryAction) {
            Button("Close", systemImage: "xmark") { model.close() }
        }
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
