import XCTest

final class NotesListUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSwipeToDeleteRemovesTheRow() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-seedNotes", "3"]
        app.launch()
        let newest = app.buttons["Book notes 2"]
        XCTAssertTrue(newest.waitForExistence(timeout: 10))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Notes list"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        newest.swipeLeft()
        app.buttons["Delete"].tap()

        XCTAssertTrue(newest.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Grocery list 1"].exists)
    }
}
