import SwiftUI

/// The few things only iOS has. The package also builds on a Mac, so its tests can run without a simulator.
extension View {
    @ViewBuilder public func cover<Item: Identifiable, Content: View>(_ item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> Content) -> some View {
        #if os(iOS)
        fullScreenCover(item: item, content: content)
        #else
        sheet(item: item, content: content)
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
        let bold = UIFont.systemFont(ofSize: 34, weight: .bold)
        let rounded = UIFont(descriptor: bold.fontDescriptor.withDesign(.rounded) ?? bold.fontDescriptor, size: 34)
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: rounded), .foregroundColor: UIColor(Color.text)]
        #endif
    }
}
