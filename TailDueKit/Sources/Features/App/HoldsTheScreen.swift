import SwiftUI

extension View {
    /// On what a page shows in a sheet of its own. A reminder that is tapped meanwhile waits until the sheet has closed,
    /// so a form is never thrown away.
    func holdsTheScreen() -> some View { modifier(HoldsTheScreen()) }
}

private struct HoldsTheScreen: ViewModifier {
    @Environment(AppModel.self) private var app
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content.onAppear { app.hold(id, true) }.onDisappear { app.hold(id, false) }
    }
}
