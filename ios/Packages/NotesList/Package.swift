// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NotesList",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "NotesList", targets: ["NotesList"])
    ],
    dependencies: [
        .package(path: "../NoteCore")
    ],
    targets: [
        .target(name: "NotesList", dependencies: ["NoteCore"]),
        .testTarget(name: "NotesListTests", dependencies: ["NotesList", "NoteCore"])
    ]
)
