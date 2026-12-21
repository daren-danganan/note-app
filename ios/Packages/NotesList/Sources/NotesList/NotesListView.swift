import SwiftUI
import SwiftData
import NoteCore

public struct NotesListView: View {
    @Query(sort: \Note.lastEditedAt, order: .reverse) private var notes: [Note]
    private let list: NotesListViewModel
    private let onOpen: (Note) -> Void

    public init(list: NotesListViewModel, onOpen: @escaping (Note) -> Void) {
        self.list = list
        self.onOpen = onOpen
    }

    public var body: some View {
        List {
            ForEach(notes) { note in
                Button {
                    onOpen(note)
                } label: {
                    NoteRowView(row: NoteRow(note: note))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(note.title)
            }
            .onDelete { offsets in
                offsets.map { notes[$0] }.forEach(list.delete)
            }
        }
        .listStyle(.plain)
        .accessibilityIdentifier("notesList")
        .overlay {
            if notes.isEmpty {
                ContentUnavailableView("No notes yet", systemImage: "note.text", description: Text("Tap the pencil to start one."))
            }
        }
    }
}

struct NoteRowView: View {
    let row: NoteRow

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(row.title)
                .font(.headline)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(row.lastEditedAt, format: .dateTime.month(.abbreviated).day())
                    .foregroundStyle(.secondary)
                Text(row.preview)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .font(.subheadline)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
