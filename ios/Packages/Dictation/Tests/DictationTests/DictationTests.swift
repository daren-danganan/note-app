import Foundation
import Testing
import NoteCore
@testable import Dictation

@MainActor
@Suite struct DictationTests {
    let recognizer = FakeSpeechRecognizer()

    private func makeController(text: String = "", cursor: Int = 0) -> (DictationController, FakeTarget) {
        let target = FakeTarget(text: text, cursor: cursor)
        let controller = DictationController(recognizer: recognizer)
        controller.target = target
        return (controller, target)
    }

    @Test func tappingMicStartsDictationAndTappingAgainStopsIt() async {
        let (controller, _) = makeController()

        await controller.toggle()
        #expect(controller.state == .listening)

        await controller.toggle()
        #expect(controller.state == .idle)
        #expect(recognizer.stopCount == 1)
    }

    @Test func recognizedTextIsInsertedAtTheCursor() async {
        let (controller, target) = makeController(text: "Buy  today", cursor: 4)

        await controller.toggle()
        await recognizer.emit("milk")

        #expect(target.state.text == "Buy milk today")
        #expect(target.state.cursor == 8)
    }

    @Test func partialResultsReplaceThePreviousPartialText() async {
        let (controller, target) = makeController(text: "", cursor: 0)

        await controller.toggle()
        await recognizer.emit("hello")
        await recognizer.emit("hello wor")
        await recognizer.emit("hello world")

        #expect(target.state.text == "hello world")
    }

    @Test func aSpaceIsAddedBeforeDictatedTextWhenNeeded() async {
        let (controller, target) = makeController(text: "Note:", cursor: 5)

        await controller.toggle()
        await recognizer.emit("call Sam")

        #expect(target.state.text == "Note: call Sam")
    }

    @Test func finalResultEndsTheSession() async {
        let (controller, target) = makeController()

        await controller.toggle()
        await recognizer.emit("done", isFinal: true)

        #expect(target.state.text == "done")
        #expect(controller.state == .idle)
    }

    @Test func onDeviceRecognitionIsUsedWhenAvailable() async {
        recognizer.supportsOnDeviceRecognition = true
        let (controller, _) = makeController()

        await controller.toggle()

        #expect(recognizer.startedOnDevice == [true])
    }

    @Test func serverRecognitionIsUsedWhenOnDeviceIsUnavailable() async {
        recognizer.supportsOnDeviceRecognition = false
        let (controller, _) = makeController()

        await controller.toggle()

        #expect(recognizer.startedOnDevice == [false])
    }

    @Test func deniedPermissionShowsAnExplanationWithASettingsLink() async {
        recognizer.authorization = .denied
        let (controller, _) = makeController()

        await controller.toggle()

        #expect(controller.state == .denied)
        #expect(recognizer.startedOnDevice.isEmpty)
        #expect(DictationController.permissionExplanation.contains("Settings"))
    }

    @Test func closingTheNoteStopsDictation() async {
        let (controller, target) = makeController()
        await controller.toggle()

        controller.noteClosed()
        await recognizer.emit("too late")

        #expect(controller.state == .idle)
        #expect(recognizer.stopCount == 1)
        #expect(target.state.text == "")
    }
}
