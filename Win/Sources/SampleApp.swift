import SampleCore
import WinUI

/// The application object. `SwiftApplication` initializes the Windows Runtime and runs the message loop.
@main
public final class SampleApp: SwiftApplication {

    private var mainWindow: MainWindow?

    // MARK: - SwiftApplication

    /// The build stages the Windows App SDK next to the executable, so users don't need to install it.
    override public class var windowsAppSdkSelfContained: Bool { true }

    public required init() {
        super.init()
    }

    override public func onLaunched(_ args: WinUI.LaunchActivatedEventArgs) {
        super.onLaunched(args)
        let taskList = TaskList()
        for title in ["Build the app", "Look around in the code", "Write your own app"] {
            taskList.add(title: title)
        }
        taskList.setCompleted(true, taskID: taskList.tasks[0].id)
        let window = MainWindow(taskList: taskList)
        mainWindow = window
        logErrors("show the main window") {
            try window.activate()
        }
    }
}
