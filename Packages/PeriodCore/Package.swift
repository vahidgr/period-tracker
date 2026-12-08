// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "PeriodCore",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .watchOS(.v26),
    ],
    products: [
        .library(name: "PeriodCore", targets: ["PeriodCore"]),
    ],
    targets: [
        .target(name: "PeriodCore"),
        .testTarget(name: "PeriodCoreTests", dependencies: ["PeriodCore"]),
    ]
)
