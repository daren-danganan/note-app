import SwiftUI
import SwiftData
import NoteCore
import NoteEditor
import NotesList
import Tags
import Dictation
import Sync

@main
struct NoteApp: App {
    private let container: ModelContainer
    private let syncMode: SyncMode
    @State private var syncNotice: String?
    @State private var editor: NoteEditorViewModel
    private let list: NotesListViewModel
    @State private var dictation: DictationController
    @Environment(\.scenePhase) private var scenePhase

    init() {
        StartupSignposts.beginLaunch()
        let (container, syncMode) = AppContainer.make(arguments: ProcessInfo.processInfo.arguments)
        self.container = container
        self.syncMode = syncMode
        list = NotesListViewModel(context: container.mainContext)
        _dictation = State(initialValue: DictationController(recognizer: Self.makeRecognizer()))
        _editor = State(initialValue: NoteEditorViewModel(
            context: container.mainContext,
            saver: BackgroundNoteSaver(modelContainer: container) { note, context in
                try TagService(context: context).syncHashtags(of: note)
            }
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView(editor: editor, list: list, dictation: dictation, syncNotice: $syncNotice)
                .task { syncNotice = await Self.syncNotice(for: syncMode) }
                .modelContainer(container)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                Task { await editor.flushPendingSave() }
            }
        }
    }

    private static func syncNotice(for mode: SyncMode) async -> String? {
        if ProcessInfo.processInfo.arguments.contains("-uiTesting") && !ProcessInfo.processInfo.arguments.contains("-liveSync") {
            return nil
        }
        let signedIn = await Task.detached(priority: .utility) { SyncNotice.isSignedInToICloud }.value
        return SyncNotice.message(mode: mode, isSignedInToICloud: signedIn)
    }

    @MainActor
    private static func makeRecognizer() -> any SpeechRecognizing {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-scriptedDictation"), arguments.indices.contains(index + 1) {
            return ScriptedSpeechRecognizer(phrase: arguments[index + 1])
        }
        return AppleSpeechRecognizer()
    }
}

extension NoteEditorViewModel: @retroactive DictationTarget {
    public func applyDictation(_ transform: (DictationText) -> DictationText) {
        apply(transform)
    }
}
