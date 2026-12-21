#if os(iOS)
import AVFoundation
import Foundation
import Speech

@MainActor
public final class AppleSpeechRecognizer: SpeechRecognizing {
    private lazy var recognizer = SFSpeechRecognizer(locale: .current)
    private lazy var audioEngine = AVAudioEngine()
    private var isRunning = false
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    public init() {}

    public var supportsOnDeviceRecognition: Bool {
        recognizer?.supportsOnDeviceRecognition ?? false
    }

    public func requestAuthorization() async -> SpeechAuthorization {
        let speech = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard speech == .authorized else { return .denied }
        let microphone = await AVAudioApplication.requestRecordPermission()
        return microphone ? .authorized : .denied
    }

    public func start(onDevice: Bool) throws -> AsyncStream<SpeechResult> {
        guard let recognizer, recognizer.isAvailable else {
            throw CocoaError(.featureUnsupported)
        }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = onDevice
        request.addsPunctuation = true
        self.request = request

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        audioEngine.prepare()
        try audioEngine.start()
        isRunning = true

        let (stream, continuation) = AsyncStream<SpeechResult>.makeStream()
        task = recognizer.recognitionTask(with: request) { result, error in
            if let result {
                continuation.yield(SpeechResult(text: result.bestTranscription.formattedString, isFinal: result.isFinal))
            }
            if error != nil || result?.isFinal == true {
                continuation.finish()
            }
        }
        return stream
    }

    public func stop() {
        guard isRunning else { return }
        isRunning = false
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
#endif
