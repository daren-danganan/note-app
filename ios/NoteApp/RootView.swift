import SwiftUI
import SwiftData
import NoteCore
import NoteEditor
import NotesList

struct RootView: View {
    @Bindable var editor: NoteEditorViewModel
    let list: NotesListViewModel
    @State private var isEditing = false
    private let reportsLaunchTime = ProcessInfo.processInfo.arguments.contains("-reportLaunchTime")

    var body: some View {
        NavigationStack {
            NotesListView(list: list) { note in
                editor.open(note)
                isEditing = true
            }
            .navigationTitle("Notes")
            .onAppear {
                if reportsLaunchTime {
                    print("LAUNCH_MS", LaunchTimer.millisecondsSinceProcessStart() ?? -1)
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editor.createNewNote()
                        isEditing = true
                    } label: {
                        Label("New note", systemImage: "square.and.pencil")
                    }
                    .accessibilityIdentifier("newNoteButton")
                }
            }
            .navigationDestination(isPresented: $isEditing) {
                NoteEditorView(editor: editor)
            }
        }
    }
}
