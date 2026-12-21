// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MarkdownToolbar",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MarkdownToolbar", targets: ["MarkdownToolbar"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "MarkdownToolbar", dependencies: ["NoteCore"]),
        .testTarget(name: "MarkdownToolbarTests", dependencies: ["MarkdownToolbar", "NoteCore"]),
        .testTarget(name: "MarkdownToolbarPerformanceTests", dependencies: ["MarkdownToolbar", "NoteCore"])
    ]
)
