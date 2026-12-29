// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "bare-minimum",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BareMinimumCore"),
        .executableTarget(name: "BareMinimum", dependencies: ["BareMinimumCore"]),
        .testTarget(name: "BareMinimumCoreTests", dependencies: ["BareMinimumCore"]),
    ]
)
