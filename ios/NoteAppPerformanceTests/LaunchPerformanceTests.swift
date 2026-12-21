import XCTest

final class LaunchPerformanceTests: XCTestCase {
    private func startupInterval(_ name: String) -> XCTOSSignpostMetric {
        XCTOSSignpostMetric(subsystem: "com.darendanganan.NoteApp", category: "Startup", name: name)
    }

    @MainActor
    func testColdLaunchToTheNotesList() {
        let options = XCTMeasureOptions()
        options.iterationCount = 5

        measure(metrics: [XCTOSSignpostMetric.applicationLaunch, startupInterval("LaunchToNotesList")], options: options) {
            let app = XCUIApplication()
            app.launchArguments = ["-uiTesting", "-resetStore"]
            app.launch()
            XCTAssertTrue(app.buttons["newNoteButton"].waitForExistence(timeout: 10))
            app.terminate()
        }
    }

    @MainActor
    func testNewNoteToKeyboardReady() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-resetStore", "-seedNotes", "50"]
        app.launch()
        let options = XCTMeasureOptions()
        options.iterationCount = 5

        measure(metrics: [startupInterval("NewNoteToKeyboard")], options: options) {
            app.buttons["newNoteButton"].tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
            Thread.sleep(forTimeInterval: 0.5)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            XCTAssertTrue(app.buttons["newNoteButton"].waitForExistence(timeout: 5))
        }
    }
}
