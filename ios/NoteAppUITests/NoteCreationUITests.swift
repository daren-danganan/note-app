import XCTest

final class NoteCreationUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTappingNewNoteOpensEditorWithKeyboardShown() {
        let app = launch(resettingStore: true)

        app.buttons["newNoteButton"].tap()

        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        expectation(for: NSPredicate(format: "hasKeyboardFocus == true"), evaluatedWith: editor)
        waitForExpectations(timeout: 5)
        attachScreenshot(of: app, named: "New note with keyboard ready")
    }

    @MainActor
    func testTypedTextIsStillThereAfterRelaunch() {
        var app = launch(resettingStore: true)
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.typeText("# Groceries\nmilk")
        attachScreenshot(of: app, named: "Typed note")
        XCUIDevice.shared.press(.home)
        app.terminate()

        app = launch(resettingStore: false)
        let row = app.buttons["Groceries"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "Note kept after relaunch")
        row.tap()

        XCTAssertEqual(app.textViews["noteEditor"].value as? String, "# Groceries\nmilk")
    }

    @MainActor
    private func launch(resettingStore: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + (resettingStore ? ["-resetStore"] : [])
        app.launch()
        return app
    }

    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
