import XCTest

final class MarkdownToolbarUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testToolbarBoldAndChecklistWhileTyping() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))

        app.buttons["Checkbox"].tap()
        editor.typeText("milk\n")
        app.buttons["Bold"].tap()
        editor.typeText("eggs")

        XCTAssertEqual(editor.value as? String, "- [ ] milk\n- [ ] **eggs**")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Markdown toolbar"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testEveryToolbarButtonIsFullyVisibleWithoutScrolling() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        XCTAssertTrue(app.textViews["noteEditor"].waitForExistence(timeout: 5))
        let screen = app.windows.firstMatch.frame

        for label in ["Heading", "Bold", "Italic", "Bullet list", "Numbered list", "Checkbox", "Quote", "Code", "Link", "Table", "dictationButton"] {
            let button = app.buttons[label]
            XCTAssertTrue(button.waitForExistence(timeout: 2), "\(label) is missing")
            XCTAssertTrue(screen.contains(button.frame), "\(label) is cut off at \(button.frame)")
        }
        let rightEdges = ["Table", "dictationButton"].map { app.buttons[$0].frame }
        XCTAssertLessThanOrEqual(rightEdges[0].maxX, rightEdges[1].minX, "Table overlaps the mic button")
    }
}
