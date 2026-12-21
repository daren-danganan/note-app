import Foundation

@MainActor
public final class ScriptedSpeechRecognizer: SpeechRecognizing {
    private let phrase: String
    private var feeding: Task<Void, Never>?

    public init(phrase: String) {
        self.phrase = phrase
    }

    public var supportsOnDeviceRecognition: Bool { true }

    public func requestAuthorization() async -> SpeechAuthorization { .authorized }

    public func start(onDevice: Bool) throws -> AsyncStream<SpeechResult> {
        let (stream, continuation) = AsyncStream<SpeechResult>.makeStream()
        let words = phrase.split(separator: " ").map(String.init)
        feeding = Task {
            var spoken: [String] = []
            for (index, word) in words.enumerated() {
                try? await Task.sleep(for: .milliseconds(150))
                spoken.append(word)
                continuation.yield(SpeechResult(text: spoken.joined(separator: " "), isFinal: index == words.count - 1))
            }
            continuation.finish()
        }
        return stream
    }

    public func stop() {
        feeding?.cancel()
    }
}
