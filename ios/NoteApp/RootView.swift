import SwiftUI
import SwiftData
import NoteCore
import NoteEditor

struct RootView: View {
    @Bindable var editor: NoteEditorViewModel
    @Query(sort: \Note.lastEditedAt, order: .reverse) private var notes: [Note]
    @State private var isEditing = false
    private let reportsLaunchTime = ProcessInfo.processInfo.arguments.contains("-reportLaunchTime")

    var body: some View {
        NavigationStack {
            List(notes) { note in
                Button(note.title) {
                    editor.open(note)
                    isEditing = true
                }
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
