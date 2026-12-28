import SwiftUI

/// Other apps on the phone. Each answers whether it opened, because a tablet cannot call and an app can be missing.
public enum PhoneApps {
    public static func call(_ number: String) async -> Bool { await open("tel:\(number)") }

    /// The messaging app the owner chose for the phone, or Apple's Messages.
    public static func message(_ number: String) async -> Bool {
        if #available(iOS 18.2, *), await open("im:\(number)") { return true }
        return await open("sms:\(number)")
    }

    public static func write(to address: String) async -> Bool { await open("mailto:\(address)") }

    public static func directions(to address: String) async -> Bool {
        var link = URLComponents(string: "https://maps.apple.com/")
        link?.queryItems = [URLQueryItem(name: "daddr", value: address)]
        return await open(link?.url)
    }

    private static func open(_ link: String) async -> Bool { await open(URL(string: link)) }

    private static func open(_ url: URL?) async -> Bool {
        #if canImport(UIKit)
        guard let url else { return false }
        return await UIApplication.shared.open(url)
        #else
        false
        #endif
    }
}
