// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MarkdownFiles",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MarkdownFiles", targets: ["MarkdownFiles"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "MarkdownFiles", dependencies: ["NoteCore"]),
        .testTarget(name: "MarkdownFilesTests", dependencies: ["MarkdownFiles", "NoteCore"]),
        .testTarget(
            name: "MarkdownFilesPerformanceTests",
            dependencies: ["MarkdownFiles", "NoteCore", .product(name: "NoteCoreTestSupport", package: "NoteCore")]
        )
    ]
)
