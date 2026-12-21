import XCTest

final class DictationUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testDictatedTextAppearsAtTheCursor() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-scriptedDictation", "pick up the dry cleaning"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.typeText("Errands:")

        app.buttons["dictationButton"].tap()

        let finished = NSPredicate(format: "value == %@", "Errands: pick up the dry cleaning")
        expectation(for: finished, evaluatedWith: editor)
        waitForExpectations(timeout: 10)
        XCTAssertEqual(app.buttons["dictationButton"].label, "Dictate")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Dictation"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
