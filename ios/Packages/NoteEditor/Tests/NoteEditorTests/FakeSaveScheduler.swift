import Foundation
@testable import NoteEditor

@MainActor
final class FakeSaveScheduler: SaveScheduling {
    private struct Pending {
        let id: Int
        let fireAt: Duration
        let action: @MainActor () -> Void
    }

    private var now: Duration = .zero
    private var nextID = 0
    private var pending: [Pending] = []
    private(set) var firedCount = 0

    var pendingCount: Int { pending.count }

    func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> SaveCancellation {
        nextID += 1
        let id = nextID
        pending.append(Pending(id: id, fireAt: now + delay, action: action))
        return SaveCancellation { [weak self] in
            self?.pending.removeAll { $0.id == id }
        }
    }

    func advance(by duration: Duration) {
        now += duration
        let due = pending.filter { $0.fireAt <= now }
        pending.removeAll { $0.fireAt <= now }
        for item in due {
            firedCount += 1
            item.action()
        }
    }
}
