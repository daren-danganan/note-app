#if os(iOS)
import SwiftUI
import UIKit
import NoteCore

struct MarkdownTextView<Accessory: View>: UIViewRepresentable {
    let editor: NoteEditorViewModel
    let onReturn: ReturnKeyHandler?
    let styleProvider: StyleProvider?
    let accessory: Accessory

    func makeCoordinator() -> Coordinator {
        Coordinator(editor: editor, onReturn: onReturn, styleProvider: styleProvider)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView(usingTextLayoutManager: false)
        textView.layoutManager.delegate = context.coordinator.hiddenMarkers
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        textView.delegate = context.coordinator
        textView.text = editor.text
        textView.selectedRange = editor.selection
        textView.accessibilityIdentifier = "noteEditor"
        context.coordinator.restyle(textView)
        if Accessory.self != EmptyView.self {
            let host = UIHostingController(rootView: accessory)
            let container = UIInputView(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 48), inputViewStyle: .keyboard)
            host.view.backgroundColor = .clear
            host.view.frame = container.bounds
            host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            container.addSubview(host.view)
            textView.inputAccessoryView = container
            context.coordinator.accessoryHost = host
        }
        context.coordinator.appliedEditCount = editor.programmaticEditCount
        if editor.wantsKeyboardFocus {
            DispatchQueue.main.async { textView.becomeFirstResponder() }
        }
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        context.coordinator.onReturn = onReturn
        guard context.coordinator.appliedEditCount != editor.programmaticEditCount else { return }
        context.coordinator.appliedEditCount = editor.programmaticEditCount
        let selection = editor.selection
        if textView.text != editor.text {
            textView.text = editor.text
        }
        textView.selectedRange = selection
        context.coordinator.restyle(textView)
        editor.selectionChanged(to: selection)
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        let editor: NoteEditorViewModel
        var onReturn: ReturnKeyHandler?
        let styleProvider: StyleProvider?
        let hiddenMarkers = HiddenMarkerLayoutDelegate()
        var appliedEditCount = 0
        var accessoryHost: UIViewController?
        private var styledText: String?
        private var styledLines = NSRange(location: NSNotFound, length: 0)

        init(editor: NoteEditorViewModel, onReturn: ReturnKeyHandler?, styleProvider: StyleProvider?) {
            self.editor = editor
            self.onReturn = onReturn
            self.styleProvider = styleProvider
        }

        func restyle(_ textView: UITextView) {
            guard let styleProvider else { return }
            let text = textView.text ?? ""
            let selection = textView.selectedRange
            let lines = (text as NSString).lineRange(for: selection)
            guard text != styledText || lines != styledLines else { return }
            styledText = text
            styledLines = lines
            MarkdownStyleApplier.apply(styleProvider(text, selection), to: textView.textStorage)
            textView.typingAttributes = MarkdownStyleApplier.baseAttributes
            if textView.selectedRange != selection {
                textView.selectedRange = selection
            }
        }

        func textViewDidChange(_ textView: UITextView) {
            restyle(textView)
            editor.bodyChanged(to: textView.text)
            editor.selectionChanged(to: textView.selectedRange)
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            restyle(textView)
            editor.selectionChanged(to: textView.selectedRange)
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            guard text == "\n", let onReturn else { return true }
            let state = TextEditState(text: textView.text, selection: range)
            guard let result = onReturn(state) else { return true }
            textView.text = result.text
            textView.selectedRange = result.selection
            restyle(textView)
            editor.bodyChanged(to: result.text)
            editor.selectionChanged(to: result.selection)
            return false
        }
    }
}
#endif
