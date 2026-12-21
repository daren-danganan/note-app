import Foundation
@testable import Dictation

@MainActor
final class FakeSpeechRecognizer: SpeechRecognizing {
    var authorization: SpeechAuthorization = .authorized
    var supportsOnDeviceRecognition = true
    private(set) var startedOnDevice: [Bool] = []
    private(set) var stopCount = 0
    private var continuation: AsyncStream<SpeechResult>.Continuation?

    func requestAuthorization() async -> SpeechAuthorization {
        authorization
    }

    func start(onDevice: Bool) throws -> AsyncStream<SpeechResult> {
        startedOnDevice.append(onDevice)
        let (stream, continuation) = AsyncStream<SpeechResult>.makeStream()
        self.continuation = continuation
        return stream
    }

    func stop() {
        stopCount += 1
        continuation?.finish()
        continuation = nil
    }

    func emit(_ text: String, isFinal: Bool = false) async {
        continuation?.yield(SpeechResult(text: text, isFinal: isFinal))
        if isFinal { continuation?.finish() }
        for _ in 0..<5 { await Task.yield() }
    }
}

@MainActor
final class FakeTarget: DictationTarget {
    var state: TextEditStateBox

    init(text: String, cursor: Int) {
        state = TextEditStateBox(text: text, cursor: cursor)
    }

    func applyDictation(_ transform: (DictationText) -> DictationText) {
        let result = transform(DictationText(text: state.text, selection: NSRange(location: state.cursor, length: 0)))
        state = TextEditStateBox(text: result.text, cursor: result.selection.location)
    }
}

struct TextEditStateBox {
    let text: String
    let cursor: Int
}
