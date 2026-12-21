import SwiftUI
import SwiftData
import NoteCore
import NoteEditor
import NotesList
import Tags
import MarkdownToolbar
import Search

enum Route: Hashable {
    case editor
    case tagBrowser
    case tag(String)
}

struct RootView: View {
    @Bindable var editor: NoteEditorViewModel
    let list: NotesListViewModel
    @State private var path: [Route] = []
    @State private var isEditingTags = false
    @State private var search = SearchViewModel()
    @Environment(\.modelContext) private var context
    private let reportsLaunchTime = ProcessInfo.processInfo.arguments.contains("-reportLaunchTime")

    var body: some View {
        NavigationStack(path: $path) {
            SearchableNotes(list: list, search: search, onOpen: open, onOpenID: open)
                .searchable(text: $search.text, prompt: "Search notes and tags")
                .onChange(of: search.text) { old, new in
                    if old.isEmpty && !new.isEmpty {
                        search.rebuildIndex(context: context)
                    }
                }
                .navigationTitle("Notes")
                .onAppear {
                    if reportsLaunchTime {
                        print("LAUNCH_MS", LaunchTimer.millisecondsSinceProcessStart() ?? -1)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            path.append(.tagBrowser)
                        } label: {
                            Label("Tags", systemImage: "number")
                        }
                        .accessibilityIdentifier("tagBrowserButton")
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: createNote) {
                            Label("New note", systemImage: "square.and.pencil")
                        }
                        .accessibilityIdentifier("newNoteButton")
                    }
                }
                .navigationDestination(for: Route.self) { route in
                    destination(for: route)
                }
        }
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .editor:
            NoteEditorView(editor: editor, onReturn: MarkdownInserter.returnPressed) {
                MarkdownToolbarView { element in
                    editor.apply { MarkdownInserter.apply(element, to: $0) }
                }
            }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isEditingTags = true
                        } label: {
                            Label("Note tags", systemImage: "tag")
                        }
                        .accessibilityIdentifier("noteTagsButton")
                    }
                }
                .sheet(isPresented: $isEditingTags) {
                    if let note = editor.openNote {
                        NoteTagsEditor(note: note)
                    }
                }
        case .tagBrowser:
            TagBrowserView { name in path.append(.tag(name)) }
        case .tag(let name):
            TaggedNotesView(name: name, onOpen: open)
        }
    }

    private func createNote() {
        editor.createNewNote()
        path.append(.editor)
    }

    private func open(_ id: PersistentIdentifier) {
        if let note = context.model(for: id) as? Note {
            open(note)
        }
    }

    private func open(_ note: Note) {
        editor.open(note)
        path.append(.editor)
    }
}

struct SearchableNotes: View {
    @Environment(\.isSearching) private var isSearching
    @Environment(\.modelContext) private var context
    let list: NotesListViewModel
    let search: SearchViewModel
    let onOpen: (Note) -> Void
    let onOpenID: (PersistentIdentifier) -> Void

    var body: some View {
        Group {
            if isSearching {
                SearchView(search: search, onOpen: onOpenID)
            } else {
                NotesListView(list: list, onOpen: onOpen)
            }
        }
        .onChange(of: isSearching) { _, searching in
            if searching {
                search.rebuildIndex(context: context)
            } else {
                search.selectedTags = []
            }
        }
    }
}
