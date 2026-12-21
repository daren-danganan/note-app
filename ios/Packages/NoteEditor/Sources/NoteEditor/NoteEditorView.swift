import SwiftUI
import NoteCore

public typealias ReturnKeyHandler = (TextEditState) -> TextEditState?

public struct NoteEditorView<Accessory: View>: View {
    @Bindable private var editor: NoteEditorViewModel
    private let accessory: Accessory
    private let onReturn: ReturnKeyHandler?
    private let styleProvider: StyleProvider?
    private let onCheckboxTap: CheckboxTapHandler?
    private let tableProvider: TableProvider?
    private let onTableEdit: TableEditHandler?

    public init(
        editor: NoteEditorViewModel,
        onReturn: ReturnKeyHandler? = nil,
        styleProvider: StyleProvider? = nil,
        onCheckboxTap: CheckboxTapHandler? = nil,
        tableProvider: TableProvider? = nil,
        onTableEdit: TableEditHandler? = nil,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.editor = editor
        self.onReturn = onReturn
        self.styleProvider = styleProvider
        self.onCheckboxTap = onCheckboxTap
        self.tableProvider = tableProvider
        self.onTableEdit = onTableEdit
        self.accessory = accessory()
    }

    public var body: some View {
        textArea
            .accessibilityIdentifier("noteEditor")
            .navigationTitle(editor.title)
            .onDisappear {
                Task { await editor.closeNote() }
            }
    }

    @ViewBuilder
    private var textArea: some View {
        #if os(iOS)
        MarkdownTextView(editor: editor, onReturn: onReturn, styleProvider: styleProvider, onCheckboxTap: onCheckboxTap, tableProvider: tableProvider, onTableEdit: onTableEdit, accessory: accessory)
            .ignoresSafeArea(.keyboard, edges: .bottom)
        #else
        TextEditor(text: Binding(get: { editor.text }, set: { editor.bodyChanged(to: $0) }))
            .padding(.horizontal)
        #endif
    }
}

extension NoteEditorView where Accessory == EmptyView {
    public init(editor: NoteEditorViewModel) {
        self.init(editor: editor, onReturn: nil) { EmptyView() }
    }
}
