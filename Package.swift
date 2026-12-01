// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MinccinoCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "MinccinoCore", targets: ["MinccinoCore"]),
    ],
    targets: [
        .target(name: "MinccinoCore"),
        .testTarget(name: "MinccinoCoreTests", dependencies: ["MinccinoCore"]),
    ],
    swiftLanguageModes: [.v6]
)
