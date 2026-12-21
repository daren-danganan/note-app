import SwiftUI
import SwiftData
import UIKit
import UniformTypeIdentifiers
import NoteCore
import MarkdownFiles

@MainActor
@Observable
final class FileTransfers {
    var progress: Double?
    var progressTitle = ""
    var sharedFiles: SharedFiles?
    var importMessage: String?

    struct SharedFiles: Identifiable {
        let id = UUID()
        let urls: [URL]
    }

    func export(_ notes: [Note]) async {
        guard !notes.isEmpty else { return }
        progressTitle = notes.count == 1 ? "Exporting note" : "Exporting \(notes.count) notes"
        progress = 0
        defer { progress = nil }
        do {
            let writer = try FolderFileWriter.freshExportFolder()
            let urls = try await MarkdownExporter(writer: writer).export(notes) { [weak self] in self?.progress = $0 }
            sharedFiles = SharedFiles(urls: urls)
        } catch {
            importMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    func importFiles(_ urls: [URL], into context: ModelContext) async {
        progressTitle = "Importing \(urls.count) files"
        progress = 0
        defer { progress = nil }
        let report = await MarkdownImporter(reader: LocalFileReader()).importFiles(urls, into: context) { [weak self] in
            self?.progress = $0
        }
        var message = "Imported \(report.importedCount) of \(urls.count) files."
        if !report.skipped.isEmpty {
            message += "\nSkipped: " + report.skipped.map { "\($0.fileName) (\($0.reason))" }.joined(separator: ", ")
        }
        importMessage = message
    }

    static let markdownTypes: [UTType] = [UTType(filenameExtension: "md") ?? .plainText, .plainText]
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct FileTransferOverlay: ViewModifier {
    @Bindable var transfers: FileTransfers

    func body(content: Content) -> some View {
        content
            .overlay {
                if let progress = transfers.progress {
                    VStack(spacing: 12) {
                        Text(transfers.progressTitle).font(.headline)
                        ProgressView(value: progress)
                            .accessibilityIdentifier("transferProgress")
                    }
                    .padding(24)
                    .frame(maxWidth: 280)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .sheet(item: $transfers.sharedFiles) { files in
                ActivityView(items: files.urls)
                    .presentationDetents([.medium, .large])
            }
            .alert("Import finished", isPresented: Binding(
                get: { transfers.importMessage != nil },
                set: { if !$0 { transfers.importMessage = nil } }
            )) {
                Button("OK") { transfers.importMessage = nil }
            } message: {
                Text(transfers.importMessage ?? "")
            }
    }
}
