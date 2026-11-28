// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BabyNurseryWatchCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "BabyNurseryWatchCore",
            targets: ["BabyNurseryWatchCore"]
        ),
    ],
    targets: [
        .target(
            name: "BabyNurseryWatchCore"
        ),
        .testTarget(
            name: "BabyNurseryWatchCoreTests",
            dependencies: ["BabyNurseryWatchCore"]
        ),
    ]
)