import os
import UIKit

@MainActor
enum StartupSignposts {
    private static let signposter = OSSignposter(subsystem: "com.darendanganan.NoteApp", category: "Startup")
    private static var launch: OSSignpostIntervalState?
    private static var hasFinishedLaunch = false
    private static var newNote: OSSignpostIntervalState?
    private static var keyboardObserver: NSObjectProtocol?

    static func beginLaunch() {
        guard launch == nil, !hasFinishedLaunch else { return }
        launch = signposter.beginInterval("LaunchToNotesList")
    }

    static func notesListDrewFirstFrame() {
        guard let launch else { return }
        signposter.endInterval("LaunchToNotesList", launch)
        self.launch = nil
        hasFinishedLaunch = true
    }

    static func beginNewNote() {
        if let newNote {
            signposter.endInterval("NewNoteToKeyboard", newNote)
        }
        newNote = signposter.beginInterval("NewNoteToKeyboard")
        if keyboardObserver == nil {
            keyboardObserver = NotificationCenter.default.addObserver(
                forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main
            ) { _ in
                MainActor.assumeIsolated { keyboardBecameReady() }
            }
        }
    }

    private static func keyboardBecameReady() {
        guard let newNote else { return }
        signposter.endInterval("NewNoteToKeyboard", newNote)
        self.newNote = nil
    }
}
