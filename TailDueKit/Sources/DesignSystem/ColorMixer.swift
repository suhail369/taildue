import SwiftUI

#if canImport(UIKit)
/// SwiftUI's own colour button cannot be restyled to look like the other swatches, so the picker behind it is opened directly.
struct ColorMixer: UIViewControllerRepresentable {
    @Binding var color: Color
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIColorPickerViewController {
        let picker = UIColorPickerViewController()
        picker.supportsAlpha = false
        picker.selectedColor = UIColor(color)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIColorPickerViewController, context: Context) { context.coordinator.mixer = self }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIColorPickerViewControllerDelegate {
        var mixer: ColorMixer

        init(_ mixer: ColorMixer) { self.mixer = mixer }

        func colorPickerViewController(_ picker: UIColorPickerViewController, didSelect color: UIColor, continuously: Bool) { mixer.color = Color(color) }

        func colorPickerViewControllerDidFinish(_ picker: UIColorPickerViewController) { mixer.dismiss() }
    }
}
#else
struct ColorMixer: View {
    @Binding var color: Color

    var body: some View { ColorPicker(selection: $color, supportsOpacity: false) { EmptyView() }.padding() }
}
#endif
