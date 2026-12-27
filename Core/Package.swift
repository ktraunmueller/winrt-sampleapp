// swift-tools-version: 6.0

import PackageDescription

// Used for the unit tests on all platforms, and by a macOS app. The Windows app builds the same sources
// with CMakeLists.txt.
let package = Package(
    name: "SampleCore",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "SampleCore", type: .static, targets: ["SampleCore"])
    ],
    targets: [
        .target(name: "SampleCore"),
        .testTarget(name: "SampleCoreTests", dependencies: ["SampleCore"])
    ],
    swiftLanguageModes: [.v6]
)
