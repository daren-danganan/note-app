// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NoteCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "NoteCore", targets: ["NoteCore"]),
        .library(name: "NoteCoreTestSupport", targets: ["NoteCoreTestSupport"])
    ],
    targets: [
        .target(name: "NoteCore"),
        .target(name: "NoteCoreTestSupport", dependencies: ["NoteCore"]),
        .testTarget(name: "NoteCoreTests", dependencies: ["NoteCore"])
    ]
)
