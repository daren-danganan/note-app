import XCTest

final class SearchUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSearchFindsANoteAsYouType() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-seedNotes", "30"]
        app.launch()
        XCTAssertTrue(app.buttons["Bug triage 29"].waitForExistence(timeout: 10))

        let field = app.searchFields.firstMatch
        field.tap()
        field.typeText("lisb")

        let results = app.buttons.matching(identifier: "searchResult")
        XCTAssertTrue(results.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(results.count, 3)
        XCTAssertTrue(app.buttons["Trip to Lisbon 23"].exists)

        app.buttons["tagFilter-work"].tap()
        XCTAssertLessThan(app.buttons.matching(identifier: "searchResult").count, 3)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Search with tag filter"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
