// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tags",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Tags", targets: ["Tags"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "Tags", dependencies: ["NoteCore"]),
        .testTarget(name: "TagsTests", dependencies: ["Tags", "NoteCore"])
    ]
)
