// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MarkdownTables",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MarkdownTables", targets: ["MarkdownTables"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "MarkdownTables", dependencies: ["NoteCore"]),
        .testTarget(name: "MarkdownTablesTests", dependencies: ["MarkdownTables", "NoteCore"])
    ]
)
