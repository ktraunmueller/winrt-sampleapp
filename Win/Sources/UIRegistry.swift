import WinUI

/// Gives access to a window's controls by key, for UI tests and for other parts of the app.
///
/// Every window has its own registry, so several windows don't interfere with each other. Register only
/// controls that are needed from the outside.
final class UIRegistry {

    enum Key: Hashable {
        case navigationView
        case navigationItem(PageID)
        case page(PageID)
        case menuItem(MenuCommand)

        case newTaskTitleBox
        case addTaskButton
        case taskFilterBox
        /// The panel with one row per visible task.
        case taskRows

        case clickButton
        case clickCountLabel

        case themeButtons
    }

    private var elements: [Key: FrameworkElement] = [:]

    func register(_ element: FrameworkElement, for key: Key) {
        elements[key] = element
    }

    /// - Returns: nil if nothing is registered for `key`, or if it isn't a `T`.
    func lookup<T: FrameworkElement>(_ key: Key) -> T? {
        elements[key] as? T
    }
}
