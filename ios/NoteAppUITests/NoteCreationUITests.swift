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
        app.buttons["Groceries"].tap()
        let reopened = app.textViews["noteEditor"]
        XCTAssertTrue(reopened.waitForExistence(timeout: 5))
        reopened.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        reopened.typeText("\neggs")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["Groceries"].waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        app.terminate()

        app = launch(resettingStore: false)
        let row = app.buttons["Groceries"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "Note kept after relaunch")
        row.tap()

        XCTAssertEqual(app.textViews["noteEditor"].value as? String, "# Groceries\nmilk\neggs")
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
