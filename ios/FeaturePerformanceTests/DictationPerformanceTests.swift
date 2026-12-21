import XCTest
import NoteCore
import Dictation

@MainActor
private final class TextTarget: DictationTarget {
    var state: DictationText

    init(state: DictationText) {
        self.state = state
    }

    func applyDictation(_ transform: (DictationText) -> DictationText) {
        state = transform(state)
    }
}

@MainActor
private final class SilentRecognizer: SpeechRecognizing {
    var supportsOnDeviceRecognition: Bool { true }
    func requestAuthorization() async -> SpeechAuthorization { .authorized }
    func start(onDevice: Bool) throws -> AsyncStream<SpeechResult> { AsyncStream { _ in } }
    func stop() {}
}

@MainActor
final class DictationPerformanceTests: XCTestCase {
    func testDictationUpdatesOnATenThousandWordNote() {
        let text = PerformanceFixture.tenThousandWordNote
        let start = DictationText(text: text, selection: NSRange(location: (text as NSString).length / 2, length: 0))
        let words = "so the plan for next quarter is to ship the notes app with dictation and search".split(separator: " ")

        measure(metrics: [XCTClockMetric()], options: PerformanceFixture.options) {
            for _ in 0..<5 {
                let target = TextTarget(state: start)
                let controller = DictationController(recognizer: SilentRecognizer())
                controller.target = target
                var spoken = ""
                for word in words {
                    spoken += spoken.isEmpty ? String(word) : " \(word)"
                    controller.apply(SpeechResult(text: spoken, isFinal: false))
                }
            }
        }
    }
}
