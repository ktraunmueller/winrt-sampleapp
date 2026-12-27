import SampleCore
import Testing
import WinSDK
import WinUI

/// Tests of the user interface. The rules of the task list are tested in SampleCoreTests.
@MainActor
@Suite(.serialized)
struct MainWindowTests {

    @Test func opensWithHomePage() async throws {
        try await UITestWindow.open { testWindow in
            #expect(testWindow.window.title == BuildInfo.appName)
            #expect(PageID.allCases.filter(testWindow.isShowing) == [.home])
        }
    }

    @Test func navigationItemsShowTheirPages() async throws {
        try await UITestWindow.open { testWindow in
            for page in PageID.allCases.reversed() {
                try await testWindow.open(page)
                try await wait(for: "the previous page to disappear") {
                    PageID.allCases.filter(testWindow.isShowing) == [page]
                }
            }
        }
    }

    @Test func shortcutsShowPagesAndCloseTheWindow() async throws {
        try await UITestWindow.open { testWindow in
            // The shortcuts work wherever the focus is, but it must be in the window.
            let homeItem: NavigationViewItem = try testWindow.control(.navigationItem(.home))
            try await testWindow.click(homeItem)
            for (index, page) in PageID.allCases.enumerated().reversed() {
                try await testWindow.press(VK_0 + Int32(index + 1), control: true, in: homeItem)
                try await testWindow.waitForPage(page)
            }
            try await testWindow.press(VK_Q, control: true, in: homeItem)
            try await wait(for: "the window to close") {
                testWindow.isClosed
            }
        }
    }

    @Test func addButtonAddsTask() async throws {
        try await UITestWindow.open { testWindow in
            try await testWindow.open(.tasks)
            let titleBox: TextBox = try testWindow.control(.newTaskTitleBox)
            titleBox.text = "Buy milk"
            try await testWindow.click(testWindow.control(.addTaskButton))
            try await wait(for: "the new task") {
                testWindow.taskRowTitles == ["Buy milk"]
            }
            #expect(titleBox.text == "")
        }
    }

    @Test func enterKeyAddsTask() async throws {
        try await UITestWindow.open { testWindow in
            try await testWindow.open(.tasks)
            let titleBox: TextBox = try testWindow.control(.newTaskTitleBox)
            try await testWindow.click(titleBox)
            titleBox.text = "Buy milk"
            try await testWindow.press(VK_RETURN, in: titleBox)
            try await wait(for: "the new task") {
                testWindow.taskRowTitles == ["Buy milk"]
            }
            #expect(titleBox.text == "")
        }
    }

    @Test func completedTaskDisappearsFromOpenTasks() async throws {
        try await UITestWindow.open(tasks: ["First", "Second"]) { testWindow in
            try await testWindow.open(.tasks)
            let filterBox: ComboBox = try testWindow.control(.taskFilterBox)
            filterBox.selectedIndex = Int32(try #require(TaskFilter.allCases.firstIndex(of: .open)))
            try await wait(for: "the open tasks") {
                testWindow.taskRowTitles == ["First", "Second"]
            }
            try await testWindow.click(#require(testWindow.taskCheckBoxes.first))
            try await wait(for: "the completed task to disappear") {
                testWindow.taskRowTitles == ["Second"]
            }
            #expect(testWindow.taskList.tasks.map(\.isCompleted) == [true, false])
        }
    }

    @Test func darkThemeAppliesToWindow() async throws {
        try await UITestWindow.open { testWindow in
            try await testWindow.open(.settings)
            let themeButtons: RadioButtons = try testWindow.control(.themeButtons)
            let navigationView: NavigationView = try testWindow.control(.navigationView)
            // Start with the light theme, because the system setting may be dark.
            for (index, theme) in [(1, ElementTheme.light), (2, .dark)] {
                themeButtons.selectedIndex = Int32(index)
                try await wait(for: "the theme to change") {
                    navigationView.actualTheme == theme
                }
            }
        }
    }
}

// Windows defines no constants for letters and digits. Their key codes are their ASCII codes.
private let VK_0: Int32 = 0x30
private let VK_Q: Int32 = 0x51

private extension UITestWindow {

    /// The check boxes on the Tasks page, one per visible task.
    var taskCheckBoxes: [CheckBox] {
        let rows: StackPanel? = window.ui.lookup(.taskRows)
        return (rows?.children.map { $0 } ?? []).compactMap { row in
            (row as? Grid)?.children.lazy.compactMap { $0 as? CheckBox }.first
        }
    }

    var taskRowTitles: [String] {
        taskCheckBoxes.compactMap { ($0.content as? TextBlock)?.text }
    }
}
