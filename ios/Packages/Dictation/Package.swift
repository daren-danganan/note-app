// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Dictation",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Dictation", targets: ["Dictation"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "Dictation", dependencies: ["NoteCore"]),
        .testTarget(name: "DictationTests", dependencies: ["Dictation", "NoteCore"]),
        .testTarget(name: "DictationPerformanceTests", dependencies: ["Dictation", "NoteCore"])
    ]
)
