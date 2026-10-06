// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "HapticKit",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10),
    ],
    products: [
        .library(name: "HapticKit", targets: ["HapticKit"]),
    ],
    targets: [
        .target(name: "HapticKit"),
        .testTarget(name: "HapticKitTests", dependencies: ["HapticKit"]),
    ]
)
