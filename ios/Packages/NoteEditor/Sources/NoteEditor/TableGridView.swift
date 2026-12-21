#if os(iOS)
import UIKit
import NoteCore

final class TableGridView: UIView, UITextFieldDelegate {
    static let rowHeight: CGFloat = 40
    private static let minimumColumnWidth: CGFloat = 72
    private static let maximumColumnWidth: CGFloat = 220

    let tableIndex: Int
    var onEdit: ((TableEdit) -> Void)?
    private let scrollView = UIScrollView()
    private var fields: [[UITextField]] = []
    private var rows: [[String]] = []
    private var pendingFocus: (row: Int, column: Int)?

    init(tableIndex: Int) {
        self.tableIndex = tableIndex
        super.init(frame: .zero)
        accessibilityIdentifier = "table-\(tableIndex)"
        scrollView.showsHorizontalScrollIndicator = true
        scrollView.alwaysBounceHorizontal = false
        addSubview(scrollView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var focusedCell: (row: Int, column: Int)? {
        for (row, cells) in fields.enumerated() {
            for (column, field) in cells.enumerated() where field.isFirstResponder {
                return (row, column)
            }
        }
        return nil
    }

    func update(rows newRows: [[String]]) {
        let sameShape = newRows.count == rows.count && newRows.first?.count == rows.first?.count
        rows = newRows
        if sameShape {
            for (row, cells) in newRows.enumerated() {
                for (column, text) in cells.enumerated() where !fields[row][column].isFirstResponder && fields[row][column].text != text {
                    fields[row][column].text = text
                }
            }
        } else {
            rebuild()
        }
        setNeedsLayout()
        if let focus = pendingFocus, fields.indices.contains(focus.row), fields[focus.row].indices.contains(focus.column) {
            pendingFocus = nil
            fields[focus.row][focus.column].becomeFirstResponder()
        }
    }

    func focusFirstCell() {
        fields.first?.first?.becomeFirstResponder()
    }

    private func rebuild() {
        let focus = focusedCell
        fields.flatMap { $0 }.forEach { $0.removeFromSuperview() }
        fields = rows.enumerated().map { row, cells in
            cells.enumerated().map { column, text in makeField(row: row, column: column, text: text) }
        }
        if pendingFocus == nil, let focus, fields.indices.contains(focus.row), fields[focus.row].indices.contains(focus.column) {
            pendingFocus = focus
        }
    }

    private func makeField(row: Int, column: Int, text: String) -> UITextField {
        let field = UITextField()
        field.text = text
        field.tag = row * 10_000 + column
        field.delegate = self
        field.font = row == 0 ? .preferredFont(forTextStyle: .headline) : .preferredFont(forTextStyle: .body)
        field.backgroundColor = row == 0 ? .secondarySystemBackground : .systemBackground
        field.layer.borderColor = UIColor.separator.cgColor
        field.layer.borderWidth = 0.5
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 8, height: 1))
        field.leftViewMode = .always
        field.rightView = menuButton(row: row, column: column)
        field.rightViewMode = .whileEditing
        field.returnKeyType = .next
        field.autocorrectionType = .no
        field.accessibilityIdentifier = "tableCell-\(tableIndex)-\(row)-\(column)"
        field.addTarget(self, action: #selector(cellChanged(_:)), for: .editingChanged)
        scrollView.addSubview(field)
        return field
    }

    private func menuButton(row: Int, column: Int) -> UIButton {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "ellipsis.circle"), for: .normal)
        button.frame = CGRect(x: 0, y: 0, width: 32, height: 32)
        button.accessibilityLabel = "Table options"
        button.showsMenuAsPrimaryAction = true
        button.menu = cellMenu(row: row, column: column)
        return button
    }

    private func cellMenu(row: Int, column: Int) -> UIMenu {
        var rowActions: [UIAction] = []
        if row > 0 {
            rowActions.append(action("Add Row Above", "arrow.up.to.line", .insertRow(at: row), focus: (row, column)))
        }
        rowActions.append(action("Add Row Below", "arrow.down.to.line", .insertRow(at: row + 1), focus: (row + 1, column)))
        let columnActions = [
            action("Add Column Before", "arrow.left.to.line", .insertColumn(at: column), focus: (row, column)),
            action("Add Column After", "arrow.right.to.line", .insertColumn(at: column + 1), focus: (row, column + 1))
        ]
        var deleteActions: [UIAction] = []
        if row > 0 {
            deleteActions.append(action("Delete Row", "trash", .deleteRow(at: row), focus: nil, destructive: true))
        }
        deleteActions.append(action("Delete Column", "trash", .deleteColumn(at: column), focus: nil, destructive: true))
        return UIMenu(children: [
            UIMenu(options: .displayInline, children: rowActions),
            UIMenu(options: .displayInline, children: columnActions),
            UIMenu(options: .displayInline, children: deleteActions)
        ])
    }

    private func action(_ title: String, _ image: String, _ edit: TableEdit, focus: (Int, Int)?, destructive: Bool = false) -> UIAction {
        UIAction(title: title, image: UIImage(systemName: image), attributes: destructive ? .destructive : []) { [weak self] _ in
            guard let self else { return }
            pendingFocus = focus.map { (row: $0.0, column: $0.1) }
            if focus == nil { endEditing(true) }
            onEdit?(edit)
        }
    }

    @objc private func cellChanged(_ field: UITextField) {
        let row = field.tag / 10_000
        let column = field.tag % 10_000
        guard rows.indices.contains(row), rows[row].indices.contains(column) else { return }
        rows[row][column] = field.text ?? ""
        onEdit?(.setCell(row: row, column: column, text: field.text ?? ""))
        layoutIfNeeded()
        scrollView.scrollRectToVisible(field.frame, animated: false)
    }

    func textFieldShouldReturn(_ field: UITextField) -> Bool {
        let row = field.tag / 10_000
        let column = field.tag % 10_000
        if column + 1 < fields[row].count {
            fields[row][column + 1].becomeFirstResponder()
        } else if row + 1 < fields.count {
            fields[row + 1][0].becomeFirstResponder()
        } else {
            pendingFocus = (row + 1, 0)
            onEdit?(.insertRow(at: row + 1))
        }
        return false
    }

    func textFieldDidEndEditing(_ field: UITextField) {
        field.rightView?.accessibilityIdentifier = nil
    }

    func textFieldDidBeginEditing(_ field: UITextField) {
        field.rightView?.accessibilityIdentifier = "tableCellMenu"
        scrollView.scrollRectToVisible(field.frame, animated: true)
    }

    private func columnWidths() -> [CGFloat] {
        let columnCount = rows.first?.count ?? 0
        return (0..<columnCount).map { column in
            let widest = rows.enumerated().map { row, cells -> CGFloat in
                let font: UIFont = row == 0 ? .preferredFont(forTextStyle: .headline) : .preferredFont(forTextStyle: .body)
                return ((cells[column]) as NSString).size(withAttributes: [.font: font]).width
            }.max() ?? 0
            return min(max(widest + 48, Self.minimumColumnWidth), Self.maximumColumnWidth)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.frame = bounds
        let widths = columnWidths()
        for (row, cells) in fields.enumerated() {
            var x: CGFloat = 0
            let y = row == 0 ? 0 : CGFloat(row) * Self.rowHeight + 1
            for (column, field) in cells.enumerated() {
                field.frame = CGRect(x: x, y: y, width: widths[column], height: Self.rowHeight)
                x += widths[column] - 0.5
            }
        }
        let contentWidth = widths.reduce(0, +)
        scrollView.contentSize = CGSize(width: contentWidth, height: bounds.height)
    }

    static func height(rowCount: Int) -> CGFloat {
        CGFloat(rowCount) * rowHeight + 1
    }
}
#endif
