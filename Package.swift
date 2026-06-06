// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BetterMagic",
    platforms: [
        .macOS(.v15),
    ],
    products: [
        .library(name: "BetterMagicCore", targets: ["BetterMagicCore"]),
        .executable(name: "BetterMagic", targets: ["BetterMagicApp"]),
    ],
    targets: [
        .target(
            name: "BetterMagicCore",
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
        .testTarget(
            name: "BetterMagicCoreTests",
            dependencies: ["BetterMagicCore"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
        .testTarget(
            name: "BetterMagicAppTests",
            dependencies: ["BetterMagicApp"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
        .executableTarget(
            name: "BetterMagicApp",
            dependencies: ["BetterMagicCore"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
    ]
)
