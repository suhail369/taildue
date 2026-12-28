import Domain
import SwiftUI
#if os(iOS)
import Contacts
import ContactsUI
#endif

extension View {
    /// The phone's own contact list. It asks for no permission, and the app gets only the contact that is tapped.
    /// Cancelling it says nothing and changes nothing.
    func contactPicker(isOpen: Binding<Bool>, picked: @escaping (ContactCopy) -> Void) -> some View {
        #if os(iOS)
        background { ContactPicker(isOpen: isOpen, picked: picked).accessibilityHidden(true) }
        #else
        self
        #endif
    }
}

#if os(iOS)
/// Apple's list closes itself, and would close a SwiftUI sheet around it too. So it is opened from an empty controller.
private struct ContactPicker: UIViewControllerRepresentable {
    @Binding var isOpen: Bool
    let picked: (ContactCopy) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIViewController(context: Context) -> UIViewController { UIViewController() }

    func updateUIViewController(_ host: UIViewController, context: Context) {
        context.coordinator.close = { isOpen = false }
        context.coordinator.picked = picked
        guard isOpen, host.presentedViewController == nil else { return }
        let list = CNContactPickerViewController()
        list.delegate = context.coordinator
        host.present(list, animated: true)
    }

    final class Coordinator: NSObject, CNContactPickerDelegate {
        var close: () -> Void = {}
        var picked: (ContactCopy) -> Void = { _ in }

        func contactPickerDidCancel(_ picker: CNContactPickerViewController) { close() }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            let copy = ContactCopy(contact)
            close()
            // The next question can only open after the list has gone.
            picker.dismiss(animated: true) { [picked] in picked(copy) }
        }
    }
}

private extension ContactCopy {
    /// Takes the name, clinic, numbers, addresses and email, and leaves everything else where it is.
    init(_ contact: CNContact) {
        func word<Value>(_ item: CNLabeledValue<Value>) -> String { item.label.map { CNLabeledValue<Value>.localizedString(forLabel: $0) } ?? "" }
        self.init(name: contact.contactType == .organization ? "" : CNContactFormatter.string(from: contact, style: .fullName) ?? "",
                  clinic: contact.organizationName,
                  phones: contact.phoneNumbers.map { Vet.Phone($0.value.stringValue, label: word($0), isMobile: [CNLabelPhoneNumberMobile, CNLabelPhoneNumberiPhone].contains($0.label)) },
                  addresses: contact.postalAddresses.map { CNPostalAddressFormatter.string(from: $0.value, style: .mailingAddress) },
                  email: contact.emailAddresses.first.map { $0.value as String } ?? "")
    }
}
#endif
