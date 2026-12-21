import XCTest

final class ScrollPerformanceTests: XCTestCase {
    @MainActor
    func testScrollingTenThousandNotesHasNoHitches() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-seedNotes", "10000"]
        app.launch()
        let list = app.collectionViews["notesList"]
        XCTAssertTrue(list.waitForExistence(timeout: 120))

        let options = XCTMeasureOptions()
        options.invocationOptions = [.manuallyStop]
        options.iterationCount = 5

        measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric], options: options) {
            list.swipeUp(velocity: .fast)
            stopMeasuring()
            list.swipeDown(velocity: .fast)
        }
    }
}
