// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BetterMaigc",
    platforms: [
        .macOS(.v15),
    ],
    products: [
        .library(name: "BetterMaigcCore", targets: ["BetterMaigcCore"]),
        .executable(name: "BetterMaigc", targets: ["BetterMaigcApp"]),
    ],
    targets: [
        .target(
            name: "BetterMaigcCore",
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
        .testTarget(
            name: "BetterMaigcCoreTests",
            dependencies: ["BetterMaigcCore"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
        .testTarget(
            name: "BetterMaigcAppTests",
            dependencies: ["BetterMaigcApp"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
        .executableTarget(
            name: "BetterMaigcApp",
            dependencies: ["BetterMaigcCore"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
    ]
)
