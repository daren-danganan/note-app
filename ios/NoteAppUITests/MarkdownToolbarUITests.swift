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
}
