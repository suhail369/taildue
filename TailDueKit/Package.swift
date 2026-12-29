// swift-tools-version: 6.2
import PackageDescription

let onMainActor: [SwiftSetting] = [.defaultIsolation(MainActor.self)]

let package = Package(
    name: "TailDueKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "TailDueKit", targets: ["Domain", "DesignSystem", "Services", "Features"])],
    targets: [
        .target(name: "Domain"),
        .target(name: "DesignSystem", resources: [.process("Animals.xcassets")], swiftSettings: onMainActor),
        .target(name: "Services", dependencies: ["Domain"]),
        .target(name: "Features", dependencies: ["Domain", "DesignSystem"], swiftSettings: onMainActor),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),
        .testTarget(name: "ServicesTests", dependencies: ["Services", "Domain"]),
        .testTarget(name: "FeaturesTests", dependencies: ["Features", "Domain"], swiftSettings: onMainActor),
    ],
    swiftLanguageModes: [.v6]
)
