/// A single to-do item of a `TaskList`.
public struct TaskItem: Equatable, Identifiable {

    public let title: String
    public internal(set) var isCompleted = false

    // MARK: - Identifiable

    /// Unique within the task's list, also after other tasks were removed.
    public let id: Int
}
