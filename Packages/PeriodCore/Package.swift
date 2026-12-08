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
    dependencies: [
        .package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.6.1")
    ],
    targets: [
        .target(
            name: "PeriodCore",
            dependencies: [
                // Lottie has no watchOS slice, so it is linked only for iOS and macOS.
                .product(name: "Lottie", package: "lottie-spm", condition: .when(platforms: [.iOS, .macOS])),
            ],
            resources: [
                .copy("Resources/Beaver"),
            ]
        ),
        .testTarget(name: "PeriodCoreTests", dependencies: ["PeriodCore"]),
    ]
)
