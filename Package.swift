// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "xLib6000",
    platforms: [
        .iOS("26.0"),
        .macOS("26.0"),
    ],
    products: [
        // Keep existing Xcode product references using the same compiled targets.
        .library(name: "AudioFeature", targets: ["xLib6000"]),
        .library(name: "RingBufferFeature", targets: ["CircularBuffer"]),
        // Products define the executables and libraries produced by a package, and make them visible to other packages.
        .library(
            name: "xLib6000",
            targets: ["xLib6000"]),
    ],
    targets: [
        .target(name: "CircularBuffer", exclude: ["README.markdown"]),
        .target(name: "AudioPackage", dependencies: ["CircularBuffer"]),
        .target(name: "xLib6000", dependencies: ["AudioPackage"]),
        .testTarget(
            name: "xLib6000Tests",
            dependencies: ["xLib6000", "AudioPackage"]),
    ],
    swiftLanguageModes: [.v6]
)
