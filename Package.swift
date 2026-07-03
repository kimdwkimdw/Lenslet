// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "Lenslet",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Lenslet", targets: ["Lenslet"])
    ],
    targets: [
        .target(name: "LensletCore"),
        .executableTarget(
            name: "Lenslet",
            dependencies: ["LensletCore"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("ImageIO"),
                .linkedFramework("UniformTypeIdentifiers")
            ]
        ),
        .testTarget(
            name: "LensletCoreTests",
            dependencies: ["LensletCore"]
        )
    ]
)
