import SwiftUI
import NoteCore

public struct NoteEditorView: View {
    @Bindable private var editor: NoteEditorViewModel
    @FocusState private var isFocused: Bool
    @State private var text: String

    public init(editor: NoteEditorViewModel) {
        self.editor = editor
        _text = State(initialValue: editor.openNote?.body ?? "")
    }

    public var body: some View {
        TextEditor(text: $text)
            .focused($isFocused)
            .padding(.horizontal)
            .accessibilityIdentifier("noteEditor")
            .navigationTitle(editor.openNote?.title ?? NoteTitle.placeholder)
            .onChange(of: text) { _, newValue in
                editor.bodyChanged(to: newValue)
            }
            .onAppear {
                isFocused = editor.wantsKeyboardFocus
            }
            .onDisappear {
                editor.closeNote()
            }
    }
}
