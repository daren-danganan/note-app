import XCTest

final class LaunchPerformanceTests: XCTestCase {
    @MainActor
    func testMeasureLaunchToFirstFrame() {
        let options = XCTMeasureOptions()
        options.iterationCount = 5

        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)], options: options) {
            let app = XCUIApplication()
            app.launchArguments = ["-uiTesting", "-resetStore"]
            app.launch()
            app.terminate()
        }
    }
}
