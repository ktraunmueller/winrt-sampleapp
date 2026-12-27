import SampleCore
import UWP
import WinUI

/// Shows and edits a `TaskList`. The page has no rules of its own: it forwards what the user does to the list,
/// and updates itself when the list has changed.
final class TasksPage: StackPanel {

    private let taskList: TaskList
    private var filter = TaskFilter.all

    private let titleBox = TextBox()
    private let filterBox = ComboBox()
    private let summaryLabel = makeText("")
    private let rows = StackPanel()
    /// The check boxes of `rows`, in the same order.
    private var checkBoxes: [(taskID: TaskItem.ID, checkBox: CheckBox)] = []

    init(taskList: TaskList, registry: UIRegistry) {
        self.taskList = taskList
        super.init()
        spacing = 12
        rows.spacing = 4
        children.append(makeTitle("Tasks"))
        children.append(makeInputRow(registry: registry))
        children.append(makeFilterBox())
        children.append(rows)
        children.append(summaryLabel)
        registry.register(titleBox, for: .newTaskTitleBox)
        registry.register(filterBox, for: .taskFilterBox)
        registry.register(rows, for: .taskRows)
        taskList.addObserver { [weak self] in
            self?.scheduleUpdate()
        }
        update()
    }

    private func makeInputRow(registry: UIRegistry) -> Grid {
        titleBox.placeholderText = "New task"
        titleBox.keyDown.addHandler { [weak self] _, args in
            guard let args, args.key == .enter else {
                return
            }
            args.handled = true
            self?.addTask()
        }
        let addButton = Button()
        addButton.content = "Add"
        addButton.style = Application.current.resources.lookup("AccentButtonStyle") as? Style
        addButton.click.addHandler { [weak self] _, _ in
            self?.addTask()
        }
        registry.register(addButton, for: .addTaskButton)
        return makeRow(stretching: titleBox, trailing: addButton)
    }

    private func makeFilterBox() -> ComboBox {
        for filter in TaskFilter.allCases {
            filterBox.items.append(filter.title)
        }
        filterBox.header = "Show"
        filterBox.selectedIndex = 0
        filterBox.selectionChanged.addHandler { [weak self] _, _ in
            guard let self, TaskFilter.allCases.indices.contains(Int(filterBox.selectedIndex)) else {
                return
            }
            filter = TaskFilter.allCases[Int(filterBox.selectedIndex)]
            update()
        }
        return filterBox
    }

    private func addTask() {
        if taskList.add(title: titleBox.text) {
            titleBox.text = ""
        }
    }

    /// Updates the page after the current event. The change may come from a row's own control, and the update
    /// may remove that row, but a control must not be removed while it is still handling its event.
    private func scheduleUpdate() {
        logErrors("schedule an update") {
            _ = try dispatcherQueue.tryEnqueue { [weak self] in
                self?.update()
            }
        }
    }

    private func update() {
        let tasks = taskList.tasks(matching: filter)
        // Keep the rows if possible, so that the keyboard focus stays where it is.
        if tasks.map(\.id) != checkBoxes.map(\.taskID) {
            rows.children.clear()
            checkBoxes.removeAll()
            for task in tasks {
                rows.children.append(makeTaskRow(task))
            }
        }
        for (task, (_, checkBox)) in zip(tasks, checkBoxes) {
            checkBox.isChecked = task.isCompleted
        }
        summaryLabel.text = "\(taskList.completedCount) of \(taskList.tasks.count) completed"
    }

    private func makeTaskRow(_ task: TaskItem) -> Grid {
        let checkBox = CheckBox()
        // Unlike a plain string, this wraps long titles.
        checkBox.content = makeText(task.title)
        checkBox.click.addHandler { [taskList, weak checkBox] _, _ in
            guard let checkBox else {
                return
            }
            taskList.setCompleted(checkBox.isChecked == true, taskID: task.id)
        }
        checkBoxes.append((taskID: task.id, checkBox: checkBox))
        let deleteButton = Button()
        // Not just an icon: screen readers read the text, and the bindings lack `AutomationProperties` to name an icon.
        deleteButton.content = "Delete"
        deleteButton.click.addHandler { [taskList] _, _ in
            taskList.remove(taskID: task.id)
        }
        return makeRow(stretching: checkBox, trailing: deleteButton)
    }
}

private extension TaskFilter {

    var title: String {
        switch self {
        case .all: return "All tasks"
        case .open: return "Open tasks"
        case .completed: return "Completed tasks"
        }
    }
}
