#if os(iOS)
import SwiftUI
import UIKit
import NoteCore

struct MarkdownTextView<Accessory: View>: UIViewRepresentable {
    let editor: NoteEditorViewModel
    let onReturn: ReturnKeyHandler?
    let styleProvider: StyleProvider?
    let onCheckboxTap: CheckboxTapHandler?
    let accessory: Accessory

    func makeCoordinator() -> Coordinator {
        Coordinator(editor: editor, onReturn: onReturn, styleProvider: styleProvider, onCheckboxTap: onCheckboxTap)
    }

    func makeUIView(context: Context) -> UITextView {
        let storage = NSTextStorage()
        let layoutManager = MarkdownLayoutManager()
        storage.addLayoutManager(layoutManager)
        let container = NSTextContainer(size: CGSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        layoutManager.addTextContainer(container)
        let textView = UITextView(frame: .zero, textContainer: container)
        layoutManager.delegate = context.coordinator.hiddenMarkers
        context.coordinator.installCheckboxTap(on: textView)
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
    final class Coordinator: NSObject, UITextViewDelegate, UIGestureRecognizerDelegate {
        let editor: NoteEditorViewModel
        var onReturn: ReturnKeyHandler?
        let styleProvider: StyleProvider?
        let onCheckboxTap: CheckboxTapHandler?
        let hiddenMarkers = HiddenMarkerLayoutDelegate()
        var appliedEditCount = 0
        var accessoryHost: UIViewController?
        private var styledText: String?
        private var styledLines = NSRange(location: NSNotFound, length: 0)

        init(editor: NoteEditorViewModel, onReturn: ReturnKeyHandler?, styleProvider: StyleProvider?, onCheckboxTap: CheckboxTapHandler?) {
            self.editor = editor
            self.onReturn = onReturn
            self.styleProvider = styleProvider
            self.onCheckboxTap = onCheckboxTap
        }

        func installCheckboxTap(on textView: UITextView) {
            guard onCheckboxTap != nil else { return }
            let tap = UITapGestureRecognizer(target: self, action: #selector(checkboxTapped(_:)))
            tap.delegate = self
            textView.addGestureRecognizer(tap)
            for other in textView.gestureRecognizers ?? [] where other !== tap {
                other.require(toFail: tap)
            }
        }

        private func checkboxCharacter(at point: CGPoint, in textView: UITextView) -> Int? {
            guard let layoutManager = textView.layoutManager as? MarkdownLayoutManager else { return nil }
            let storage = textView.textStorage
            let local = CGPoint(x: point.x - textView.textContainerInset.left, y: point.y - textView.textContainerInset.top)
            let glyph = layoutManager.glyphIndex(for: local, in: textView.textContainer)
            let character = layoutManager.characterIndexForGlyph(at: glyph)
            guard character < storage.length else { return nil }
            var range = NSRange()
            guard storage.attribute(.markdownCheckbox, at: character, effectiveRange: &range) != nil else { return nil }
            let box = layoutManager.checkboxRect(for: range, in: textView.textContainer).insetBy(dx: -12, dy: -8)
            return box.contains(local) ? range.location : nil
        }

        @objc private func checkboxTapped(_ gesture: UITapGestureRecognizer) {
            guard let textView = gesture.view as? UITextView, let onCheckboxTap,
                  let character = checkboxCharacter(at: gesture.location(in: textView), in: textView) else { return }
            let selection = textView.selectedRange
            guard let result = onCheckboxTap(TextEditState(text: textView.text, selection: selection), character) else { return }
            textView.text = result.text
            textView.selectedRange = result.selection
            styledText = nil
            restyle(textView)
            editor.bodyChanged(to: result.text)
            editor.selectionChanged(to: result.selection)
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

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let textView = gestureRecognizer.view as? UITextView else { return false }
            return checkboxCharacter(at: gestureRecognizer.location(in: textView), in: textView) != nil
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
