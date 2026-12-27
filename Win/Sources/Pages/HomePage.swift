import WinUI

/// Explains what the app is and where to find its parts in the source code.
final class HomePage: StackPanel {

    override init() {
        super.init()
        spacing = 12
        children.append(makeTitle("Native Windows apps in Swift"))
        children.append(makeText("""
            This is a WinUI 3 app written entirely in Swift. Use it as a starting point for your own app, or to \
            look up how something is done.
            """))
        children.append(makeSubtitle("Where to look"))
        children.append(makeText("""
            Core/Sources/SampleCore: the app's logic, which doesn't depend on Windows
            Win/Sources/MainWindow.swift: the window with its menu and navigation
            Win/Sources/Pages: one file per page
            Win/CMakeLists.txt: the build
            """))
    }
}
