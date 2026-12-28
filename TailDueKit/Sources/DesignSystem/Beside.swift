import SwiftUI

/// Something with a button beside it. With very large text the button goes below, so that names are not broken up.
public struct Beside<Content: View>: View {
    let content: Content
    @Environment(\.dynamicTypeSize) private var textSize

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3)) : AnyLayout(HStackLayout(spacing: Space.s2))
        layout { content }
    }
}

/// A badge beside its text, or above it when the text is very large.
public struct Labelled<Badge: View, Content: View>: View {
    let badge: Badge
    let content: Content
    @Environment(\.dynamicTypeSize) private var textSize

    public init(badge: Badge, @ViewBuilder content: () -> Content) { (self.badge, self.content) = (badge, content()) }

    public var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s3))
        layout {
            badge
            VStack(alignment: .leading, spacing: Space.s1) { content }
                // Takes as many lines as it needs, and is never cut off.
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .multilineTextAlignment(.leading)
    }
}
