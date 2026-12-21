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

        XCTAssertFalse(app.searchFields.firstMatch.exists, "The search bar should load only when asked for")
        app.buttons["searchButton"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 2))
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

    @MainActor
    func testClosingSearchReturnsToTheFullList() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-seedNotes", "5"]
        app.launch()
        XCTAssertTrue(app.buttons["Project kickoff 4"].waitForExistence(timeout: 10))

        app.buttons["searchButton"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 2))
        app.searchFields.firstMatch.typeText("kickoff")
        app.buttons["close"].firstMatch.tap()

        XCTAssertTrue(app.buttons["searchButton"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Trip to Lisbon 3"].exists)
    }
}
