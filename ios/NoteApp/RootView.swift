import SwiftUI
import SwiftData
import NoteCore
import NoteEditor
import MarkdownStyling
import MarkdownTables
import NotesList
import Tags
import MarkdownToolbar
import Search
import MarkdownFiles
import Dictation
import Sync

enum Route: Hashable {
    case editor
    case tagBrowser
    case tag(String)
}

struct RootView: View {
    @Bindable var editor: NoteEditorViewModel
    let list: NotesListViewModel
    let dictation: DictationController
    @Binding var syncNotice: String?
    @State private var path: [Route] = []
    @State private var isEditingTags = false
    @State private var search = SearchViewModel()
    @State private var isSearchLoaded = false
    @State private var isSearchPresented = false
    @State private var transfers = FileTransfers()
    @State private var isImporting = false
    @Environment(\.modelContext) private var context
    private let reportsLaunchTime = ProcessInfo.processInfo.arguments.contains("-reportLaunchTime")

    var body: some View {
        NavigationStack(path: $path) {
            SearchableNotes(list: list, search: search, onOpen: open, onOpenID: open)
                .safeAreaInset(edge: .bottom) {
                    if let syncNotice {
                        SyncNoticeBanner(message: syncNotice)
                    }
                }
                .modifier(OnDemandSearch(isLoaded: isSearchLoaded, text: $search.text, isPresented: $isSearchPresented))
                .onChange(of: isSearchPresented) { _, presented in
                    if !presented {
                        search.text = ""
                        isSearchLoaded = false
                    }
                }
                .onChange(of: search.text) { old, new in
                    if old.isEmpty && !new.isEmpty {
                        search.rebuildIndex(context: context)
                    }
                }
                .navigationTitle("Notes")
                .onAppear {
                    DispatchQueue.main.async {
                        StartupSignposts.notesListDrewFirstFrame()
                        if reportsLaunchTime {
                            print("LAUNCH_MS", LaunchTimer.millisecondsSinceProcessStart() ?? -1)
                        }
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
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button {
                                isImporting = true
                            } label: {
                                Label("Import Markdown files", systemImage: "square.and.arrow.down")
                            }
                            Button {
                                Task { await transfers.export(allNotes()) }
                            } label: {
                                Label("Export all notes", systemImage: "square.and.arrow.up")
                            }
                        } label: {
                            Label("More", systemImage: "ellipsis.circle")
                        }
                        .accessibilityIdentifier("moreMenu")
                    }
                    if !isSearchLoaded {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: loadSearch) {
                                Label("Search", systemImage: "magnifyingglass")
                            }
                            .accessibilityIdentifier("searchButton")
                        }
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
        .modifier(FileTransferOverlay(transfers: transfers))
        .fileImporter(isPresented: $isImporting, allowedContentTypes: FileTransfers.markdownTypes, allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                Task { await transfers.importFiles(urls, into: context) }
            }
        }
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .editor:
            NoteEditorView(editor: editor, onReturn: MarkdownInserter.returnPressed, styleProvider: MarkdownStyler.spans, onCheckboxTap: CheckboxToggle.toggle, tableProvider: MarkdownTable.blocks, onTableEdit: { MarkdownTable.apply($2, toTableAt: $1, in: $0) }) {
                MarkdownToolbarView { element in
                    editor.apply { state in
                        element == .table ? MarkdownTable.insertEmptyTable(in: state) : MarkdownInserter.apply(element, to: state)
                    }
                } trailing: {
                    DictationButton(controller: dictation)
                }
            }
                .onAppear { dictation.target = editor }
                .onDisappear { dictation.noteClosed() }
                .toolbar {
                    ToolbarItem(placement: .secondaryAction) {
                        Button {
                            Task {
                                await editor.flushPendingSave()
                                if let note = editor.openNote {
                                    await transfers.export([note])
                                }
                            }
                        } label: {
                            Label("Export note", systemImage: "square.and.arrow.up")
                        }
                        .accessibilityIdentifier("exportNoteButton")
                    }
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

    private func loadSearch() {
        isSearchLoaded = true
        DispatchQueue.main.async {
            isSearchPresented = true
        }
    }

    private func allNotes() -> [Note] {
        (try? context.fetch(FetchDescriptor<Note>(sortBy: [SortDescriptor(\.lastEditedAt, order: .reverse)]))) ?? []
    }

    private func createNote() {
        StartupSignposts.beginNewNote()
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

struct OnDemandSearch: ViewModifier {
    let isLoaded: Bool
    @Binding var text: String
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        if isLoaded {
            content.searchable(text: $text, isPresented: $isPresented, prompt: "Search notes and tags")
        } else {
            content
        }
    }
}
