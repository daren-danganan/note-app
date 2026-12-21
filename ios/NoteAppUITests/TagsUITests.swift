import XCTest

final class TagsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTypingAHashtagShowsItInTheTagBrowser() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore"]
        app.launch()
        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.typeText("Standup notes #work")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        app.buttons["tagBrowserButton"].tap()
        let tag = app.buttons["work"]
        XCTAssertTrue(tag.waitForExistence(timeout: 5))
        XCTAssertEqual(tag.value as? String, "1 notes")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Tag browser"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        tag.tap()

        XCTAssertTrue(app.buttons["Standup notes #work"].waitForExistence(timeout: 5))
    }
}
