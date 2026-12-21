import Foundation

public struct SaveCancellation {
    private let cancelAction: @MainActor () -> Void

    public init(_ cancel: @escaping @MainActor () -> Void) {
        cancelAction = cancel
    }

    @MainActor public func cancel() {
        cancelAction()
    }
}

@MainActor
public protocol SaveScheduling {
    func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> SaveCancellation
}

public struct TaskSaveScheduler: SaveScheduling {
    public init() {}

    public func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> SaveCancellation {
        let task = Task { @MainActor in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            action()
        }
        return SaveCancellation { task.cancel() }
    }
}
