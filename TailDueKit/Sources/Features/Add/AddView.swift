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
    let action: Text
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                if let progress = model.state.progress { StepBar(step: progress.step, of: progress.of) }
                question.font(.question).accessibilityAddTraits(.isHeader)
                content
            }
            .page()
        }
        .scrollDismissesKeyboard(.interactively)
        .bottomBar {
            if model.state.work == .failed {
                Text("Could not save. Nothing was recorded. Try again.").font(.detail).foregroundStyle(Color.overdue)
            }
            Button { model.send(.forward) } label: { model.missing.map(\.text) ?? action }
                .buttonStyle(.wide())
                .disabled(model.missing != nil || model.isSaving)
        }
    }
}

extension AddMachine.Missing {
    var text: Text {
        switch self {
        case .name, .itemName: Text("Type a name first")
        case .kind: Text("Choose dog, cat or other")
        case .item: Text("Choose what was given")
        case .dose(.when): Text("Choose the date")
        case .dose(.date), .dose(.nextDate): Text("Set the date first")
        case .dose(.dateInFuture): Text("This date is in the future")
        case .dose(.nextTooEarly): Text("The next date is too early")
        }
    }
}
