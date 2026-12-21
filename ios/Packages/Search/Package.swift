// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Search",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Search", targets: ["Search"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "Search", dependencies: ["NoteCore"]),
        .testTarget(name: "SearchTests", dependencies: ["Search", "NoteCore"]),
        .testTarget(
            name: "SearchPerformanceTests",
            dependencies: ["Search", "NoteCore", .product(name: "NoteCoreTestSupport", package: "NoteCore")]
        )
    ]
)
