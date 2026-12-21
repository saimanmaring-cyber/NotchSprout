// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NotchSprout",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "NotchSprout", targets: ["NotchSprout"])
    ],
    targets: [
        .executableTarget(
            name: "NotchSprout",
            path: "Sources/NotchSprout"
        )
    ]
)
