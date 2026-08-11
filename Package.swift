// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BlueKeeper",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BlueKeeperCore"),
        .executableTarget(
            name: "BlueKeeper",
            dependencies: ["BlueKeeperCore"]
        ),
        .testTarget(
            name: "BlueKeeperCoreTests",
            dependencies: ["BlueKeeperCore"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
