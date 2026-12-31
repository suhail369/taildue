import SwiftUI

/// The few things only iOS has. The package also builds on a Mac, so its tests can run without a simulator.
extension View {
    @ViewBuilder public func cover<Item: Identifiable, Content: View>(_ item: Binding<Item?>, closed: @escaping () -> Void = {}, @ViewBuilder content: @escaping (Item) -> Content) -> some View {
        #if os(iOS)
        fullScreenCover(item: item, onDismiss: closed, content: content)
        #else
        sheet(item: item, onDismiss: closed, content: content)
        #endif
    }

    /// Pages next to each other that the owner swipes through.
    @ViewBuilder public func swipedPages() -> some View {
        #if os(iOS)
        tabViewStyle(.page(indexDisplayMode: .never))
        #else
        self
        #endif
    }

    /// A photo fills the whole screen, on the same deep colour in light and dark.
    @ViewBuilder public func deepScreen() -> some View {
        #if os(iOS)
        background(Color.inkDeep, ignoresSafeAreaEdges: .all)
            .foregroundStyle(Color.onDeep)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar(.hidden, for: .tabBar)
            .navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    /// Light or dark buttons at the top, for a page that has a colour of its own there. Nothing means as everywhere else.
    @ViewBuilder public func topBar(looks scheme: ColorScheme?) -> some View {
        #if os(iOS)
        toolbarColorScheme(scheme, for: .navigationBar)
        #else
        self
        #endif
    }

    /// Light or dark for everything in the app. Nothing follows the phone.
    ///
    /// The window is told, and not only the page as with `preferredColorScheme`, so sheets that are open and pages of Apple's own always agree with it.
    @ViewBuilder public func wholeApp(looks scheme: ColorScheme?) -> some View {
        #if canImport(UIKit)
        background(WindowLook(scheme: scheme))
        #else
        self
        #endif
    }

    @ViewBuilder public func inlineTitle() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}

#if canImport(UIKit)
/// Draws nothing. It is only there to reach the window it is in.
private struct WindowLook: UIViewRepresentable {
    let scheme: ColorScheme?

    func makeUIView(context: Context) -> Reach { Reach() }
    func updateUIView(_ reach: Reach, context: Context) { reach.style = UIUserInterfaceStyle(scheme) }

    final class Reach: UIView {
        var style = UIUserInterfaceStyle.unspecified { didSet { tell() } }

        /// Before anything is drawn, so the app never opens in the other one first.
        override func didMoveToWindow() {
            super.didMoveToWindow()
            tell()
        }

        private func tell() { if let window, window.overrideUserInterfaceStyle != style { window.overrideUserInterfaceStyle = style } }
    }
}
#endif

/// The phone's own list of places to send or store a file.
public struct ShareSheet: View {
    let file: URL

    public init(_ file: URL) { self.file = file }

    public var body: some View {
        #if canImport(UIKit)
        Sheet(file: file).ignoresSafeArea().presentationDetents([.medium, .large])
        #else
        EmptyView()
        #endif
    }

    #if canImport(UIKit)
    private struct Sheet: UIViewControllerRepresentable {
        let file: URL
        func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [file], applicationActivities: nil) }
        func updateUIViewController(_ sheet: UIActivityViewController, context: Context) {}
    }
    #endif
}

public enum PhoneSettings {
    /// The page of this app, with its permissions.
    public static var app: URL? {
        #if canImport(UIKit)
        URL(string: UIApplication.openSettingsURLString)
        #else
        nil
        #endif
    }

    public static var notifications: URL? {
        #if canImport(UIKit)
        URL(string: UIApplication.openNotificationSettingsURLString)
        #else
        nil
        #endif
    }
}

public enum Titles {
    /// Large titles are drawn by the system, which has to be told about the rounded letters.
    public static func useRoundedLetters() {
        #if canImport(UIKit)
        // 34 points is Apple's own size at the standard setting. The metrics grow it with the owner's text size.
        let heavy = UIFont.systemFont(ofSize: 34, weight: .heavy)
        let rounded = UIFont(descriptor: heavy.fontDescriptor.withDesign(.rounded) ?? heavy.fontDescriptor, size: 34)
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: rounded), .foregroundColor: UIColor(Color.text)]
        #endif
    }
}
