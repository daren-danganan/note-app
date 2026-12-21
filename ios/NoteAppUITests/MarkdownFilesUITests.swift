import XCTest

final class MarkdownFilesUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testExportAllNotesOpensTheShareSheet() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-seedNotes", "5"]
        app.launch()
        XCTAssertTrue(app.buttons["Project kickoff 4"].waitForExistence(timeout: 10))

        app.buttons["moreMenu"].tap()
        app.buttons["Export all notes"].tap()

        let shareSheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 10))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Export share sheet"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
