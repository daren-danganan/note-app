// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MarkdownStyling",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MarkdownStyling", targets: ["MarkdownStyling"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "MarkdownStyling", dependencies: ["NoteCore"]),
        .testTarget(name: "MarkdownStylingTests", dependencies: ["MarkdownStyling", "NoteCore"])
    ]
)
