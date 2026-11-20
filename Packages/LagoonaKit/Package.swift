// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "LagoonaKit",
    platforms: [.iOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "LagoonaKit", targets: ["LagoonaKit"]),
    ],
    targets: [
        .target(name: "LagoonaKit"),
        .testTarget(name: "LagoonaKitTests", dependencies: ["LagoonaKit"], resources: [.copy("Fixtures")]),
    ]
)
