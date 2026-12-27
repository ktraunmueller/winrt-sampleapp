/// Selects which tasks of a `TaskList` are shown.
public enum TaskFilter: CaseIterable {
    case all
    case open
    case completed
}

/// The app's model: an ordered list of tasks.
///
/// The user interface displays this state and forwards the user's actions. All rules are implemented here, so
/// that they are the same on every platform, and can be tested without a user interface.
/// Not thread-safe: use it from the main thread only.
public final class TaskList {

    public typealias ObserverID = Int

    public private(set) var tasks: [TaskItem] = []

    public var completedCount: Int {
        tasks.count { $0.isCompleted }
    }

    private var nextTaskID = 0
    private var nextObserverID = 0
    private var observers: [(id: ObserverID, handler: () -> Void)] = []

    public init() {}

    public func tasks(matching filter: TaskFilter) -> [TaskItem] {
        switch filter {
        case .all:
            return tasks
        case .open:
            return tasks.filter { !$0.isCompleted }
        case .completed:
            return tasks.filter { $0.isCompleted }
        }
    }

    /// Appends a task. Whitespace around the title is removed.
    /// - Returns: false if there is no title, in which case nothing is added.
    @discardableResult
    public func add(title: String) -> Bool {
        let title = title.trimmingWhitespace()
        guard !title.isEmpty else {
            return false
        }
        tasks.append(TaskItem(title: title, id: nextTaskID))
        nextTaskID += 1
        notifyObservers()
        return true
    }

    /// Marks a task as completed or open. Does nothing if the task doesn't exist or is in that state already.
    public func setCompleted(_ isCompleted: Bool, taskID: TaskItem.ID) {
        guard let index = tasks.firstIndex(where: { $0.id == taskID }), tasks[index].isCompleted != isCompleted else {
            return
        }
        tasks[index].isCompleted = isCompleted
        notifyObservers()
    }

    /// Removes a task. Does nothing if it doesn't exist.
    public func remove(taskID: TaskItem.ID) {
        guard let index = tasks.firstIndex(where: { $0.id == taskID }) else {
            return
        }
        tasks.remove(at: index)
        notifyObservers()
    }

    // Observation

    /// Calls `handler` after every change, until the observer is removed.
    /// The list retains `handler`, so capture views weakly.
    @discardableResult
    public func addObserver(_ handler: @escaping () -> Void) -> ObserverID {
        let id = nextObserverID
        nextObserverID += 1
        observers.append((id: id, handler: handler))
        return id
    }

    public func removeObserver(_ id: ObserverID) {
        observers.removeAll { $0.id == id }
    }

    private func notifyObservers() {
        for observer in observers {
            observer.handler()
        }
    }
}

private extension String {

    /// Like Foundation's `trimmingCharacters(in:)`, without depending on Foundation.
    func trimmingWhitespace() -> String {
        guard let start = firstIndex(where: { !$0.isWhitespace }),
              let end = lastIndex(where: { !$0.isWhitespace }) else {
            return ""
        }
        return String(self[start...end])
    }
}
