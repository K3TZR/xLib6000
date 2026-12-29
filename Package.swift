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
        // Products define the executables and libraries produced by a package, and make them visible to other packages.
        .library(
            name: "xLib6000",
            targets: ["xLib6000"]),
    ],
    dependencies: [
        .package(url: "https://github.com/K3TZR/AudioPackage.git", from: "1.0.0"),
    ],
    targets: [
        // Targets are the basic building blocks of a package. A target can define a module or a test suite.
        // Targets can depend on other targets in this package, and on products in packages which this package depends on.
        .target(
            name: "xLib6000",
            dependencies: [
                .product(name: "AudioPackage", package: "AudioPackage"),
                .product(name: "RingBufferPackage", package: "AudioPackage"),
            ]),
        .testTarget(
            name: "xLib6000Tests",
            dependencies: ["xLib6000"]),
    ],
    swiftLanguageModes: [.v6]
)
