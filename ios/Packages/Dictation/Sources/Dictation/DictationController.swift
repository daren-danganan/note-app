import Foundation
import Observation
import NoteCore

@MainActor
@Observable
public final class DictationController {
    public enum State: Equatable {
        case idle, listening, denied, failed
    }

    public static let permissionExplanation = "Dictation needs access to Speech Recognition and the microphone. You can turn them on in Settings."

    public private(set) var state: State = .idle
    public weak var target: DictationTarget?

    private let recognizer: any SpeechRecognizing
    private var listening: Task<Void, Never>?
    private var inserter = DictationInserter()

    public init(recognizer: any SpeechRecognizing) {
        self.recognizer = recognizer
    }

    public func toggle() async {
        if state == .listening {
            stop()
        } else {
            await start()
        }
    }

    public func noteClosed() {
        stop()
    }

    public func dismissProblem() {
        if state == .denied || state == .failed {
            state = .idle
        }
    }

    private func start() async {
        guard await recognizer.requestAuthorization() == .authorized else {
            state = .denied
            return
        }
        let stream: AsyncStream<SpeechResult>
        do {
            stream = try recognizer.start(onDevice: recognizer.supportsOnDeviceRecognition)
        } catch {
            state = .failed
            return
        }
        inserter = DictationInserter()
        state = .listening
        listening = Task { [weak self] in
            for await result in stream {
                guard let self, self.state == .listening else { return }
                self.apply(result)
                if result.isFinal { break }
            }
            self?.finish()
        }
    }

    public func apply(_ result: SpeechResult) {
        target?.applyDictation { [self] in inserter.insert(result.text, into: $0) }
    }

    private func stop() {
        guard state == .listening else { return }
        state = .idle
        listening?.cancel()
        listening = nil
        recognizer.stop()
    }

    private func finish() {
        guard state == .listening else { return }
        state = .idle
        listening = nil
        recognizer.stop()
    }
}
