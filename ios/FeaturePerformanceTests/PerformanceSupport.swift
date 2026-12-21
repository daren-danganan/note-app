import Foundation
import SwiftData
import XCTest
import NoteCoreTestSupport

enum PerformanceFixture {
    @MainActor static let tenThousandNotes: ModelContainer = {
        do {
            return try SeededNoteStore.make(noteCount: 10_000)
        } catch {
            fatalError("Could not seed the performance fixture: \(error)")
        }
    }()

    static let tenThousandWordNote: String = {
        let line = "Planning notes for the #work kickoff with links https://example.com/#anchor and `#code` plus #ideas to revisit\n"
        let wordsPerLine = line.split(separator: " ").count
        return String(repeating: line, count: 10_000 / wordsPerLine + 1)
    }()

    static var options: XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        return options
    }
}

@MainActor
func runToCompletion(_ work: @escaping @MainActor () async throws -> Void) {
    var finished = false
    var failure: Error?
    Task { @MainActor in
        do { try await work() } catch { failure = error }
        finished = true
    }
    while !finished {
        RunLoop.main.run(mode: .default, before: .now.addingTimeInterval(0.001))
    }
    if let failure {
        XCTFail("\(failure)")
    }
}
