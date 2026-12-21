import XCTest

final class LiveStylingUITests: XCTestCase {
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
    func testHeadingAndBoldAreStyledWhileTyping() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))

        editor.typeText("# Groceries\n")
        editor.typeText("Buy **fresh** bread and *ripe* pears #food\n`code` and [a link](https://example.com)\n> Keep it simple\n\n- [x] milk\neggs")
        attachScreenshot(app, named: "Markers hidden except on the line being edited")

        editor.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02)).tap()
        attachScreenshot(app, named: "Cursor on the heading reveals its marker")

        XCTAssertEqual(editor.value as? String, "# Groceries\nBuy **fresh** bread and *ripe* pears #food\n`code` and [a link](https://example.com)\n> Keep it simple\n\n- [x] milk\n- [ ] eggs")
    }

    @MainActor
    func testTypingInAStyledNoteKeepsTheCursor() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))

        editor.typeText("# Plan\nship **it** today")
        editor.typeText(" now")

        XCTAssertEqual(editor.value as? String, "# Plan\nship **it** today now")
    }

    @MainActor
    func testTappingACheckboxTogglesIt() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.typeText("# Shopping\n- [ ] milk\n\nnotes")
        attachScreenshot(app, named: "Unchecked checkbox")

        let checkbox = editor.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 26, dy: 58))
        checkbox.tap()
        XCTAssertEqual(editor.value as? String, "# Shopping\n- [x] milk\nnotes")
        attachScreenshot(app, named: "Checked after a tap")

        editor.typeText("!")
        XCTAssertEqual(editor.value as? String, "# Shopping\n- [x] milk\nnotes!")

        checkbox.tap()
        XCTAssertEqual(editor.value as? String, "# Shopping\n- [ ] milk\nnotes!")
    }
}
