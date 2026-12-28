import DesignSystem
import Domain
import SwiftUI

struct Toast: Identifiable {
    let id = UUID()
    let text: String
    let undo: [Records.Change]
}

extension AppModel {
    func tell(_ text: String, undo: [Records.Change]) { toast = Toast(text: text, undo: undo) }

    /// Saves, and offers to take it back.
    func save(_ changes: [Records.Change], telling text: String) async throws {
        let undo = records.undo(of: changes)
        try await save(changes)
        tell(text, undo: undo)
    }
}

extension View {
    /// Above the tab bar, so it covers neither the way back nor another button.
    func toastPlace() -> some View { modifier(ToastPlace(isOnPage: false)) }

    /// For a page with a button of its own at the bottom, which the message would cover. Goes before `bottomBar`.
    func toastAboveBar() -> some View { modifier(ToastPlace(isOnPage: true)) }
}

private struct ToastPlace: ViewModifier {
    let isOnPage: Bool
    @State private var id = UUID()
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @State private var undoFailed = false

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let toast = app.toast, app.toastPage == (isOnPage ? id : nil) {
                    ToastBar(Text(verbatim: toast.text)) { undo(toast) }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .task(id: toast.id) {
                            AccessibilityNotification.Announcement(toast.text).post()
                            // Finding the button takes longer when the screen is read aloud.
                            try? await Task.sleep(for: .seconds(isVoiceOverOn ? 30 : 8))
                            if !Task.isCancelled, app.toast?.id == toast.id { app.toast = nil }
                        }
                }
            }
            .onAppear { if isOnPage { app.toastPage = id } }
            .onDisappear { if app.toastPage == id { app.toastPage = nil } }
            .animation(.easeOut(duration: 0.2), value: app.toast?.id)
            .alert("Could not undo. Try again.", isPresented: $undoFailed) {}
    }

    private func undo(_ toast: Toast) {
        Task { do { try await app.save(toast.undo) } catch { undoFailed = true } }
    }
}
