// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NoteEditor",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "NoteEditor", targets: ["NoteEditor"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "NoteEditor", dependencies: ["NoteCore"]),
        .testTarget(name: "NoteEditorTests", dependencies: ["NoteEditor", "NoteCore"])
    ]
)
