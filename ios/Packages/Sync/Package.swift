// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Sync",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Sync", targets: ["Sync"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "Sync", dependencies: ["NoteCore"]),
        .testTarget(name: "SyncTests", dependencies: ["Sync", "NoteCore"])
    ]
)
