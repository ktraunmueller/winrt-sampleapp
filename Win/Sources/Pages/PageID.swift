import UWP
import WinUI

/// The pages of the main window. To add a page, add a case here, and create its view in `MainWindow.makePage`.
enum PageID: String, CaseIterable {
    case home
    case tasks
    case controls
    case drawing
    case settings

    var title: String {
        switch self {
        case .home: return "Home"
        case .tasks: return "Tasks"
        case .controls: return "Controls"
        case .drawing: return "Drawing"
        case .settings: return "Settings"
        }
    }

    var symbol: Symbol {
        switch self {
        case .home: return .home
        case .tasks: return .list
        case .controls: return .allApps
        case .drawing: return .edit
        case .settings: return .setting
        }
    }

    /// Pressed together with Ctrl.
    var shortcutKey: UWP.VirtualKey {
        switch self {
        case .home: return .number1
        case .tasks: return .number2
        case .controls: return .number3
        case .drawing: return .number4
        case .settings: return .number5
        }
    }
}
