import SwiftUI

/// Something that is on or off, with a line that says why it matters.
public struct SwitchRow: View {
    let title: Text
    let detail: Text?
    @Binding var isOn: Bool

    public init(_ title: Text, detail: Text? = nil, isOn: Binding<Bool>) { (self.title, self.detail, _isOn) = (title, detail, isOn) }

    public var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                title.font(.rowTitle)
                detail?.font(.detail).foregroundStyle(Color.textQuiet)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .tint(.ink)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 52)
    }
}
