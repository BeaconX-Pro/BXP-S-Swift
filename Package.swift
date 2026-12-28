// swift-tools-version: 6.2
import PackageDescription

// This manifest exposes the SDK at the repository root, so that a client app can
// depend on it directly:
//
//   .package(url: "https://github.com/BeaconX-Pro/BXP-S-Swift.git", branch: "main")
//
// The SDK sources live in MKBXPSSwiftProject/SDK and are shared with the example
// Xcode project, there is only a single copy of the source code. The blelib
// xcframework shipped inside this repository is exposed as a binary target, so a
// client app does not need to drag it in manually.
let package = Package(
    name: "MKBXPSSensorSDK",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "MKBXPSSensorSDK", targets: ["MKBXPSSensorSDK"])
    ],
    dependencies: [
        .package(url: "https://github.com/MOKO-iOS-Base-Library/MKSwiftBleModule.git", from: "1.1.3"),
        .package(url: "https://github.com/MOKO-iOS-Base-Library/MKBaseSwiftModule.git", from: "1.1.2")
    ],
    targets: [
        .binaryTarget(
            name: "blelib",
            path: "MKBXPSSwiftProject/blelib.xcframework"
        ),
        .target(
            name: "MKBXPSSensorSDK",
            dependencies: [
                "blelib",
                .product(name: "MKSwiftBleModule", package: "MKSwiftBleModule"),
                .product(name: "MKBaseSwiftModule", package: "MKBaseSwiftModule")
            ],
            path: "MKBXPSSwiftProject/SDK",
            swiftSettings: [
                .define("DEBUG", .when(configuration: .debug)),
                // The Xcode project builds this SDK with "Default Actor Isolation = MainActor",
                // keep the SPM target consistent with it.
                .defaultIsolation(MainActor.self)
            ],
            linkerSettings: [.linkedFramework("CoreBluetooth")]
        )
    ],
    swiftLanguageModes: [.v5]
)
