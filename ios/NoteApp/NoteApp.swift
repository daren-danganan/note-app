import SwiftUI
import SwiftData
import NoteCore
import NoteEditor

@main
struct NoteApp: App {
    private let container: ModelContainer
    @State private var editor: NoteEditorViewModel

    init() {
        let container = AppContainer.make(arguments: ProcessInfo.processInfo.arguments)
        self.container = container
        _editor = State(initialValue: NoteEditorViewModel(context: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            RootView(editor: editor)
                .modelContainer(container)
        }
    }
}
