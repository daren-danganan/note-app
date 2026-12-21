import XCTest

final class ListMemoryPerformanceTests: XCTestCase {
    @MainActor
    func testOpeningTheListWithTenThousandNotes() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-seedNotes", "10000"]
        app.launch()
        XCTAssertTrue(app.collectionViews["notesList"].waitForExistence(timeout: 120))
        app.terminate()
        app.launchArguments = ["-uiTesting"]
        let options = XCTMeasureOptions()
        options.iterationCount = 5

        measure(metrics: [XCTMemoryMetric(application: app)], options: options) {
            app.launch()
            XCTAssertTrue(app.collectionViews["notesList"].waitForExistence(timeout: 30))
        }
    }
}
