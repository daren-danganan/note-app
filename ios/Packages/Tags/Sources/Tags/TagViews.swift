import SwiftUI
import SwiftData
import NoteCore

public struct TagBrowserView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \NoteCore.Tag.name) private var tags: [NoteCore.Tag]
    private let onSelect: (String) -> Void

    public init(onSelect: @escaping (String) -> Void) {
        self.onSelect = onSelect
    }

    public var body: some View {
        let counts = tags
            .map { TagCount(name: $0.name, noteCount: $0.notes?.count ?? 0) }
            .filter { $0.noteCount > 0 }
        List(counts, id: \.name) { count in
            Button {
                onSelect(count.name)
            } label: {
                HStack {
                    Label("#\(count.name)", systemImage: "number")
                    Spacer()
                    Text(verbatim: String(count.noteCount))
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityLabel(count.name)
            .accessibilityValue("\(count.noteCount) notes")
        }
        .navigationTitle("Tags")
        .overlay {
            if counts.isEmpty {
                ContentUnavailableView("No tags yet", systemImage: "number", description: Text("Type #tag in a note, or add tags from a note."))
            }
        }
    }
}

public struct TaggedNotesView: View {
    @Environment(\.modelContext) private var context
    @Query private var tags: [NoteCore.Tag]
    private let name: String
    private let onOpen: (Note) -> Void

    public init(name: String, onOpen: @escaping (Note) -> Void) {
        self.name = name
        self.onOpen = onOpen
        _tags = Query(filter: #Predicate<NoteCore.Tag> { $0.name == name })
    }

    public var body: some View {
        let notes = (tags.first?.notes ?? []).sorted { $0.lastEditedAt > $1.lastEditedAt }
        List(notes) { note in
            Button(note.title) { onOpen(note) }
        }
        .navigationTitle("#\(name)")
    }
}

public struct NoteTagsEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var newTag = ""
    private let note: Note

    public init(note: Note) {
        self.note = note
    }

    public var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("Add a tag", text: $newTag)
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            #endif
                            .autocorrectionDisabled()
                            .onSubmit(addTag)
                            .accessibilityIdentifier("newTagField")
                        Button("Add", action: addTag)
                            .disabled(TagName.normalized(newTag).isEmpty)
                    }
                }
                Section("Tags on this note") {
                    ForEach((note.tags ?? []).sorted { $0.name < $1.name }) { tag in
                        Text("#\(tag.name)")
                    }
                    .onDelete { offsets in
                        let sorted = (note.tags ?? []).sorted { $0.name < $1.name }
                        for index in offsets {
                            try? TagService(context: context).remove(sorted[index].name, from: note)
                        }
                    }
                }
            }
            .navigationTitle("Tags")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func addTag() {
        try? TagService(context: context).add(newTag, to: note)
        newTag = ""
    }
}
