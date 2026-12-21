import SwiftUI
import NoteCore

public struct NoteEditorView: View {
    @Bindable private var editor: NoteEditorViewModel
    @FocusState private var isFocused: Bool

    public init(editor: NoteEditorViewModel) {
        self.editor = editor
    }

    public var body: some View {
        TextEditor(text: Binding(get: { editor.text }, set: { editor.bodyChanged(to: $0) }))
            .focused($isFocused)
            .padding(.horizontal)
            .accessibilityIdentifier("noteEditor")
            .navigationTitle(editor.title)
            .onAppear {
                isFocused = editor.wantsKeyboardFocus
            }
            .onDisappear {
                Task { await editor.closeNote() }
            }
    }
}
