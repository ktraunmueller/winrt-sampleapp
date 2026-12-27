import SampleCore
import UWP
import WinAppSDK
import WinUI

/// The app's main window: a menu bar above a navigation view that shows one page at a time.
final class MainWindow: Window {

    private static let initialSize = SizeInt32(width: 1100, height: 750)

    let ui = UIRegistry()

    private let taskList: TaskList
    private let navigationView = NavigationView()
    /// Shows the current page and scrolls it if necessary.
    private let pageScroller = ScrollViewer()
    private var root: Grid!
    /// Pages are created when they are first shown, and then keep their state.
    private var pages: [PageID: FrameworkElement] = [:]

    init(taskList: TaskList) {
        self.taskList = taskList
        super.init()
        title = BuildInfo.appName
        logErrors("set the window icon") {
            // For the title bar, the taskbar button and the Alt+Tab switcher.
            try appWindow?.setIcon(appFolderPath + "\\Assets\\App.ico")
        }
        // On Windows 10, which has no Mica, the window gets a plain background.
        systemBackdrop = MicaBackdrop()
        resizeAndCenter(size: Self.initialSize)
        setUpNavigation()
        let menuBar = makeMainMenu(registry: ui) { [weak self] command in
            self?.perform(command)
        }
        root = makeColumn(top: menuBar, content: navigationView)
        root.actualThemeChanged.addHandler { [weak self] element, _ in
            guard let element else {
                return
            }
            self?.applyTitleBarTheme(element.actualTheme)
        }
        content = root
        applyTitleBarTheme(root.actualTheme)
        closed.addHandler { [weak self] _, _ in
            (self?.pages[.drawing] as? DrawingPage)?.releaseCanvas()
        }
        show(.home)
    }

    /// Navigates to a page.
    func show(_ page: PageID) {
        let item: NavigationViewItem? = ui.lookup(.navigationItem(page))
        navigationView.selectedItem = item
    }

    private func setUpNavigation() {
        // The built-in settings item is replaced by one that works like all others.
        navigationView.isSettingsVisible = false
        navigationView.isBackButtonVisible = .collapsed
        navigationView.openPaneLength = 200
        // Always show at least the icons. In narrow windows, the menu button would otherwise cover the page title.
        navigationView.compactModeThresholdWidth = 0
        for page in PageID.allCases {
            let item = NavigationViewItem()
            item.content = page.title
            item.icon = SymbolIcon(page.symbol)
            // Not `tag`: the bindings can't convert the string that it returns back to a Swift string.
            item.name = page.rawValue
            if page == .settings {
                navigationView.footerMenuItems.append(item)
            } else {
                navigationView.menuItems.append(item)
            }
            ui.register(item, for: .navigationItem(page))
        }
        navigationView.selectionChanged.addHandler { [weak self] _, args in
            guard let self, let item = args?.selectedItem as? NavigationViewItem,
                  let page = PageID(rawValue: item.name) else {
                return
            }
            selectionDidChange(to: page)
        }
        pageScroller.padding = Thickness(left: 32, top: 24, right: 32, bottom: 24)
        navigationView.content = pageScroller
        ui.register(navigationView, for: .navigationView)
    }

    private func selectionDidChange(to page: PageID) {
        let view = pages[page] ?? makePage(page)
        pages[page] = view
        pageScroller.content = view
    }

    private func makePage(_ page: PageID) -> FrameworkElement {
        let view: FrameworkElement
        switch page {
        case .home:
            view = HomePage()
        case .tasks:
            view = TasksPage(taskList: taskList, registry: ui)
        case .controls:
            view = ControlsPage(registry: ui)
        case .drawing:
            view = DrawingPage(taskList: taskList)
        case .settings:
            view = SettingsPage(registry: ui) { [weak self] theme in
                self?.root.requestedTheme = theme
            }
        }
        ui.register(view, for: .page(page))
        return view
    }

    private func perform(_ command: MenuCommand) {
        switch command {
        case .exit:
            logErrors("close the window") {
                try close()
            }
        case .showPage(let page):
            show(page)
        case .about:
            showDialog(title: BuildInfo.appName,
                       message: "Version \(BuildInfo.version)",
                       closeButton: "Close",
                       over: root)
        }
    }
}
