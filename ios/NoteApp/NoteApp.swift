import SwiftUI
import SwiftData
import NoteCore
import NoteEditor
import NotesList
import Tags

@main
struct NoteApp: App {
    private let container: ModelContainer
    @State private var editor: NoteEditorViewModel
    private let list: NotesListViewModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let container = AppContainer.make(arguments: ProcessInfo.processInfo.arguments)
        self.container = container
        list = NotesListViewModel(context: container.mainContext)
        _editor = State(initialValue: NoteEditorViewModel(
            context: container.mainContext,
            saver: BackgroundNoteSaver(modelContainer: container) { note, context in
                try TagService(context: context).syncHashtags(of: note)
            }
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView(editor: editor, list: list)
                .modelContainer(container)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                Task { await editor.flushPendingSave() }
            }
        }
    }
}
