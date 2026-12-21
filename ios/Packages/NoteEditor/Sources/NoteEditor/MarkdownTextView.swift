#if os(iOS)
import SwiftUI
import UIKit
import NoteCore

struct MarkdownTextView<Accessory: View>: UIViewRepresentable {
    let editor: NoteEditorViewModel
    let onReturn: ReturnKeyHandler?
    let styleProvider: StyleProvider?
    let onCheckboxTap: CheckboxTapHandler?
    let tableProvider: TableProvider?
    let onTableEdit: TableEditHandler?
    let accessory: Accessory

    func makeCoordinator() -> Coordinator {
        Coordinator(editor: editor, onReturn: onReturn, styleProvider: styleProvider, onCheckboxTap: onCheckboxTap, tableProvider: tableProvider, onTableEdit: onTableEdit)
    }

    func makeUIView(context: Context) -> UITextView {
        let storage = NSTextStorage()
        let layoutManager = MarkdownLayoutManager()
        storage.addLayoutManager(layoutManager)
        let container = NSTextContainer(size: CGSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        layoutManager.addTextContainer(container)
        let textView = NoteTextView(frame: .zero, textContainer: container)
        textView.onLayout = { [weak coordinator = context.coordinator, weak textView] in
            guard let coordinator, let textView else { return }
            coordinator.layoutTables(in: textView)
        }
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
        context.coordinator.isApplyingProgrammaticEdit = true
        if textView.text != editor.text {
            textView.text = editor.text
        }
        textView.selectedRange = selection
        context.coordinator.restyle(textView)
        context.coordinator.isApplyingProgrammaticEdit = false
        editor.selectionChanged(to: selection)
        context.coordinator.focusTableCellIfSelectionIsInside(textView)
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate, UIGestureRecognizerDelegate {
        let editor: NoteEditorViewModel
        var onReturn: ReturnKeyHandler?
        let styleProvider: StyleProvider?
        let onCheckboxTap: CheckboxTapHandler?
        let tableProvider: TableProvider?
        let onTableEdit: TableEditHandler?
        var isApplyingProgrammaticEdit = false
        private var tables: [TableBlock] = []
        private var grids: [TableGridView] = []
        private weak var textView: UITextView?
        let hiddenMarkers = HiddenMarkerLayoutDelegate()
        var appliedEditCount = 0
        var accessoryHost: UIViewController?
        private var styledText: String?
        private var styledLines = NSRange(location: NSNotFound, length: 0)

        init(editor: NoteEditorViewModel, onReturn: ReturnKeyHandler?, styleProvider: StyleProvider?, onCheckboxTap: CheckboxTapHandler?, tableProvider: TableProvider?, onTableEdit: TableEditHandler?) {
            self.editor = editor
            self.onReturn = onReturn
            self.styleProvider = styleProvider
            self.onCheckboxTap = onCheckboxTap
            self.tableProvider = tableProvider
            self.onTableEdit = onTableEdit
        }

        func layoutTables(in textView: UITextView) {
            self.textView = textView
            while grids.count > tables.count {
                grids.removeLast().removeFromSuperview()
            }
            while grids.count < tables.count {
                let grid = TableGridView(tableIndex: grids.count)
                let index = grids.count
                grid.onEdit = { [weak self] edit in self?.applyTableEdit(edit, toTable: index) }
                textView.addSubview(grid)
                grids.append(grid)
            }
            let layoutManager = textView.layoutManager
            let inset = textView.textContainerInset
            for (table, grid) in zip(tables, grids) {
                let glyphs = layoutManager.glyphRange(forCharacterRange: table.range, actualCharacterRange: nil)
                guard glyphs.length > 0 else { continue }
                layoutManager.ensureLayout(forGlyphRange: glyphs)
                let top = layoutManager.lineFragmentRect(forGlyphAt: glyphs.location, effectiveRange: nil).minY
                let frame = CGRect(
                    x: inset.left + textView.textContainer.lineFragmentPadding,
                    y: inset.top + top,
                    width: max(textView.bounds.width - inset.left - inset.right - 2 * textView.textContainer.lineFragmentPadding, 0),
                    height: TableGridView.height(rowCount: table.rows.count)
                )
                if grid.frame != frame { grid.frame = frame }
                grid.update(rows: table.rows)
            }
        }

        private func applyTableEdit(_ edit: TableEdit, toTable index: Int) {
            guard let textView, let onTableEdit, tables.indices.contains(index) else { return }
            let state = TextEditState(text: textView.text, selection: textView.selectedRange)
            guard let result = onTableEdit(state, tables[index].range.location, edit) else { return }
            isApplyingProgrammaticEdit = true
            textView.textStorage.replaceCharacters(in: NSRange(location: 0, length: textView.textStorage.length), with: result.text)
            textView.selectedRange = result.selection
            styledText = nil
            restyle(textView)
            isApplyingProgrammaticEdit = false
            editor.bodyChanged(to: result.text)
        }

        private func table(containing location: Int) -> Int? {
            tables.firstIndex { location >= $0.range.location && location <= NSMaxRange($0.range) }
        }

        func focusTableCellIfSelectionIsInside(_ textView: UITextView) {
            guard let index = table(containing: textView.selectedRange.location) else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self, grids.indices.contains(index) else { return }
                grids[index].focusFirstCell()
            }
        }

        private func moveSelectionOutOfTables(_ textView: UITextView) {
            guard textView.isFirstResponder, !isApplyingProgrammaticEdit,
                  let index = table(containing: textView.selectedRange.location) else { return }
            let end = NSMaxRange(tables[index].range)
            isApplyingProgrammaticEdit = true
            if end >= textView.textStorage.length {
                textView.textStorage.append(NSAttributedString(string: "\n", attributes: MarkdownStyleApplier.baseAttributes))
                editor.bodyChanged(to: textView.text)
            }
            textView.selectedRange = NSRange(location: end + 1, length: 0)
            isApplyingProgrammaticEdit = false
            restyle(textView)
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
            if let tableProvider {
                tables = tableProvider(text)
                MarkdownStyleApplier.applyTables(tables, to: textView.textStorage, rowHeight: TableGridView.rowHeight)
                layoutTables(in: textView)
            }
            textView.typingAttributes = MarkdownStyleApplier.baseAttributes
            if textView.selectedRange != selection {
                textView.selectedRange = selection
            }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            guard let textView = gestureRecognizer.view as? UITextView else { return false }
            return other.view === textView && other !== textView.panGestureRecognizer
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
            moveSelectionOutOfTables(textView)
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

final class NoteTextView: UITextView {
    var onLayout: (() -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?()
    }
}

#endif
