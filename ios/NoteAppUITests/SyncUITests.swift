import XCTest

final class SyncUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testAppStillWorksWithoutICloud() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-liveSync"]
        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["syncNotice"].waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Offline notice"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        app.buttons["newNoteButton"].tap()
        let editor = app.textViews["noteEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.typeText("Works offline")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["Works offline"].waitForExistence(timeout: 5))
    }
}
