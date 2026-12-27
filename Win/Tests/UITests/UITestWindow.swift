import SampleCore
import WindowsFoundation
import WinSDK
import WinUI

/// A main window with its own task list, and the means to use it like a user does.
@MainActor
final class UITestWindow {

    let window: MainWindow
    let taskList = TaskList()
    private(set) var isClosed = false

    /// Opens a window for `body` and closes it afterwards, also if the test has failed.
    static func open(tasks: [String] = [], _ body: (UITestWindow) async throws -> Void) async throws {
        let testWindow = UITestWindow(tasks: tasks)
        defer {
            testWindow.close()
        }
        try testWindow.window.activate()
        // Clicks must not end up in another app's window that happens to be in front.
        SetWindowPos(testWindow.window.hwnd, HWND(bitPattern: -1) /* HWND_TOPMOST */, 0, 0, 0, 0,
                     UINT(SWP_NOMOVE | SWP_NOSIZE))
        try await testWindow.waitForPage(.home)
        try await body(testWindow)
    }

    private init(tasks: [String]) {
        for title in tasks {
            taskList.add(title: title)
        }
        window = MainWindow(taskList: taskList)
        window.closed.addHandler { [weak self] _, _ in
            self?.isClosed = true
        }
    }

    private func close() {
        guard !isClosed else {
            return
        }
        logErrors("close the test window") {
            try window.close()
        }
    }

    /// Returns a control from the window's registry.
    func control<T: FrameworkElement>(_ key: UIRegistry.Key) throws -> T {
        guard let control: T = window.ui.lookup(key) else {
            throw UITestError("No \(T.self) is registered for \(key)")
        }
        return control
    }

    func isShowing(_ page: PageID) -> Bool {
        let view: FrameworkElement? = window.ui.lookup(.page(page))
        return view?.isLoaded == true
    }

    func waitForPage(_ page: PageID) async throws {
        try await wait(for: "the \(page.title) page") {
            isShowing(page)
        }
    }

    /// Navigates by clicking the page's navigation item.
    func open(_ page: PageID) async throws {
        try await click(control(.navigationItem(page)))
        try await waitForPage(page)
    }

    /// Clicks the center of `element` with the mouse.
    func click(_ element: FrameworkElement) async throws {
        try await wait(for: "\(element) to be shown") {
            element.isLoaded && element.actualWidth > 0
        }
        try element.updateLayout()
        guard let hwnd = window.hwnd, let xamlRoot = element.xamlRoot else {
            throw UITestError("Cannot locate \(element) on the screen")
        }
        let center = WindowsFoundation.Point(x: Float(element.actualWidth / 2), y: Float(element.actualHeight / 2))
        let position = try element.transformToVisual(nil).transformPoint(center)
        // WinUI's coordinates are independent of the display scaling and relative to the window's content.
        let scale = xamlRoot.rasterizationScale
        var point = POINT(x: LONG(Double(position.x) * scale), y: LONG(Double(position.y) * scale))
        ClientToScreen(hwnd, &point)
        let windowAtPoint = GetAncestor(WindowFromPoint(point), UINT(GA_ROOT))
        guard windowAtPoint == hwnd else {
            throw UITestError("\(element) is covered by another window: \(describe(windowAtPoint))")
        }
        try await movePointer(to: point, over: element)
        var pointerPosition = POINT()
        GetCursorPos(&pointerPosition)
        guard abs(pointerPosition.x - point.x) <= 2, abs(pointerPosition.y - point.y) <= 2 else {
            throw UITestError("The mouse was moved during the test")
        }
        try UITestInput.click()
        // The click activates the window if necessary. Keyboard input needs that.
        try await wait(for: "the window to become active") {
            GetForegroundWindow() == hwnd
        }
    }

    /// Moves the mouse pointer until `element` notices it. For a moment after they appear, windows and pages don't
    /// react to the mouse yet, and a click would be lost.
    private func movePointer(to point: POINT, over element: FrameworkElement) async throws {
        var isPointerOver = false
        let handlers = [element.pointerEntered, element.pointerMoved].map { event in
            event.addHandler { _, _ in
                isPointerOver = true
            }
        }
        defer {
            handlers.forEach { $0.dispose() }
        }
        var moveCount: LONG = 0
        try await wait(for: "\(element) to react to the mouse") {
            // Only a change of the position counts as a movement.
            moveCount += 1
            logErrors("move the pointer") {
                try UITestInput.movePointer(to: POINT(x: point.x + moveCount % 2, y: point.y))
            }
            return isPointerOver
        }
    }

    /// Presses `key`, a `VK_` constant or an uppercase letter or digit, together with Ctrl if `control` is true.
    /// - Parameter element: must have the keyboard focus, e.g. because it was clicked before.
    func press(_ key: Int32, control: Bool = false, in element: Control) async throws {
        // The focus moves some time after the click.
        try await wait(for: "\(element) to get the keyboard focus") {
            element.focusState != .unfocused
        }
        guard let hwnd = window.hwnd, GetForegroundWindow() == hwnd else {
            throw UITestError("The window isn't active, so another app would get the keyboard input")
        }
        try UITestInput.press(key, control: control)
    }
}

/// The title and class name of a window, for error messages.
private func describe(_ hwnd: HWND?) -> String {
    let texts = [GetWindowTextW, GetClassNameW].map { getText in
        withUnsafeTemporaryAllocation(of: WCHAR.self, capacity: 256) { buffer in
            let length = getText(hwnd, buffer.baseAddress, Int32(buffer.count))
            return String(decoding: buffer.prefix(Int(length)), as: UTF16.self)
        }
    }
    return "'\(texts[0])' (\(texts[1]))"
}
