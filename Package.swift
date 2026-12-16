// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LiquidBoardCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "LiquidBoardCore",
            targets: ["LiquidBoardCore"]
        )
    ],
    targets: [
        .target(
            name: "LiquidBoardCore",
            path: "Sources/LiquidBoardCore"
        ),
        .testTarget(
            name: "LiquidBoardCoreTests",
            dependencies: ["LiquidBoardCore"],
            path: "Tests/LiquidBoardCoreTests"
        )
    ]
)
