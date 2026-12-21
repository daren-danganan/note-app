import Foundation
import NoteCore

public typealias DictationText = TextEditState

public enum SpeechAuthorization: Sendable {
    case authorized, denied
}

public struct SpeechResult: Sendable, Equatable {
    public let text: String
    public let isFinal: Bool

    public init(text: String, isFinal: Bool) {
        self.text = text
        self.isFinal = isFinal
    }
}

@MainActor
public protocol SpeechRecognizing: AnyObject {
    var supportsOnDeviceRecognition: Bool { get }
    func requestAuthorization() async -> SpeechAuthorization
    func start(onDevice: Bool) throws -> AsyncStream<SpeechResult>
    func stop()
}

@MainActor
public protocol DictationTarget: AnyObject {
    func applyDictation(_ transform: (DictationText) -> DictationText)
}
