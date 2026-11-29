// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KangChargeCore",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "KangChargeCore", targets: ["KangChargeCore"]),
        .library(name: "KangChargeUI", targets: ["KangChargeUI"]),
        .library(name: "KangChargeWidgetUI", targets: ["KangChargeWidgetUI"])
    ],
    targets: [
        .target(
            name: "KangChargeCore",
            path: "Sources/KangChargeCore",
            resources: [.process("Resources")]
        ),
        .target(
            name: "KangChargeUI",
            dependencies: ["KangChargeCore"],
            path: "Sources/KangChargeUI",
            resources: [.process("Resources")]
        ),
        .target(
            name: "KangChargeWidgetUI",
            dependencies: ["KangChargeCore", "KangChargeUI"],
            path: "Sources/KangChargeWidgetUI",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "KangChargeUITests",
            dependencies: ["KangChargeUI"],
            path: "Tests/KangChargeUITests"
        ),
        .testTarget(
            name: "KangChargeCoreTests",
            dependencies: ["KangChargeCore"],
            path: "Tests/KangChargeCoreTests"
        )
    ]
)
