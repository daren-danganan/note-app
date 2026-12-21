import SwiftUI
import SwiftData
import NoteCore
import NoteEditor

@main
struct NoteApp: App {
    private let container: ModelContainer
    @State private var editor: NoteEditorViewModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let container = AppContainer.make(arguments: ProcessInfo.processInfo.arguments)
        self.container = container
        _editor = State(initialValue: NoteEditorViewModel(
            context: container.mainContext,
            saver: BackgroundNoteSaver(modelContainer: container)
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView(editor: editor)
                .modelContainer(container)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                Task { await editor.flushPendingSave() }
            }
        }
    }
}
