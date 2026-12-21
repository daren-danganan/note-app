import XCTest

final class TablesUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func attachScreenshot(_ app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    private func noteWithAShoppingTable() -> (XCUIApplication, XCUIElement) {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.typeText("# Shopping\n")
        app.buttons["Table"].tap()
        let firstCell = app.textFields["tableCell-0-0-0"]
        XCTAssertTrue(firstCell.waitForExistence(timeout: 3))
        app.typeText("Item\nQty\nMilk\n2")
        return (app, editor)
    }

    @MainActor
    func testATableIsDrawnAsAGrid() {
        let (app, editor) = noteWithAShoppingTable()

        XCTAssertEqual(editor.value as? String, "# Shopping\n| Item | Qty |\n| --- | --- |\n| Milk | 2 |\n")
        XCTAssertEqual(app.textFields["tableCell-0-0-1"].value as? String, "Qty")
        XCTAssertEqual(app.textFields["tableCell-0-1-0"].value as? String, "Milk")
        attachScreenshot(app, named: "Table drawn as a grid")
    }

    @MainActor
    func testTappingACellEditsItInPlace() {
        let (app, editor) = noteWithAShoppingTable()

        app.textFields["tableCell-0-1-0"].tap()
        app.typeText(" and oats")

        XCTAssertEqual(editor.value as? String, "# Shopping\n| Item | Qty |\n| --- | --- |\n| Milk and oats | 2 |\n")
    }

    @MainActor
    func testAddingAndDeletingRowsAndColumns() {
        let (app, editor) = noteWithAShoppingTable()

        app.textFields["tableCell-0-1-0"].tap()
        app.buttons["tableCellMenu"].tap()
        app.buttons["Add Row Below"].tap()
        XCTAssertEqual(editor.value as? String, "# Shopping\n| Item | Qty |\n| --- | --- |\n| Milk | 2 |\n|  |  |\n")

        app.textFields["tableCell-0-1-0"].tap()
        app.buttons["tableCellMenu"].tap()
        app.buttons["Add Column After"].tap()
        XCTAssertEqual(editor.value as? String, "# Shopping\n| Item |  | Qty |\n| --- | --- | --- |\n| Milk |  | 2 |\n|  |  |  |\n")
        attachScreenshot(app, named: "Row and column added")

        app.textFields["tableCell-0-2-1"].tap()
        app.buttons["tableCellMenu"].tap()
        app.buttons["Delete Row"].tap()
        app.textFields["tableCell-0-1-1"].tap()
        app.buttons["tableCellMenu"].tap()
        app.buttons["Delete Column"].tap()
        XCTAssertEqual(editor.value as? String, "# Shopping\n| Item | Qty |\n| --- | --- |\n| Milk | 2 |\n")
    }

    @MainActor
    func testWideTablesScrollSideways() {
        let (app, _) = noteWithAShoppingTable()
        app.textFields["tableCell-0-0-0"].tap()
        app.typeText(" name and a long description")
        for _ in 0..<4 {
            app.textFields["tableCell-0-0-1"].tap()
            app.buttons["tableCellMenu"].tap()
            app.buttons["Add Column After"].tap()
        }
        let lastColumn = app.textFields["tableCell-0-0-5"]
        let firstColumn = app.textFields["tableCell-0-0-0"]
        let grid = app.otherElements["table-0"]
        XCTAssertTrue(lastColumn.waitForExistence(timeout: 2))
        grid.swipeRight()
        XCTAssertTrue(firstColumn.isHittable)
        XCTAssertFalse(lastColumn.isHittable)

        grid.swipeLeft()
        XCTAssertTrue(lastColumn.isHittable)
        lastColumn.tap()
        app.typeText("Notes")
        XCTAssertEqual(lastColumn.value as? String, "Notes")
        attachScreenshot(app, named: "Wide table scrolled sideways")

        grid.swipeRight()
        XCTAssertTrue(firstColumn.isHittable)
        attachScreenshot(app, named: "Wide table scrolled back")
    }

    @MainActor
    func testTextAroundATableEditsNormally() {
        let (app, editor) = noteWithAShoppingTable()

        editor.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        app.typeText("Remember the bags")

        XCTAssertEqual(editor.value as? String, "# Shopping\n| Item | Qty |\n| --- | --- |\n| Milk | 2 |\nRemember the bags")
        attachScreenshot(app, named: "Text after a table")
    }
}
