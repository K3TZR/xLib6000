// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "xLib6000",
    platforms: [
        .iOS("26.0"),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "xLib6000", targets: ["xLib6000"]),
        .library(name: "AudioPackage", targets: ["AudioPackage"]),
        .library(name: "BufferPackage", targets: ["BufferPackage"]),
    ],
    targets: [
        .target(
            name: "BufferPackage",
            path: "Sources/BufferPackage",
            exclude: ["README.markdown"]
        ),
        .target(name: "AudioPackage", dependencies: ["BufferPackage"]),
        .target(
            name: "xLib6000",
            dependencies: ["AudioPackage"],
            path: "Sources/ApiPackage"
        ),
        .testTarget(
            name: "xLib6000Tests",
            dependencies: ["xLib6000", "AudioPackage"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
