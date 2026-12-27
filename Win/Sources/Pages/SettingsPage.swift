import WinUI

/// The app's settings. They apply immediately and aren't saved.
final class SettingsPage: StackPanel {

    private static let themes: [(title: String, theme: ElementTheme)] = [
        ("Use system setting", .default), ("Light", .light), ("Dark", .dark)
    ]

    /// - Parameter themeHandler: called when the user has selected a theme.
    init(registry: UIRegistry, themeHandler: @escaping (ElementTheme) -> Void) {
        super.init()
        spacing = 12
        children.append(makeTitle("Settings"))
        children.append(makeThemeButtons(registry: registry, themeHandler: themeHandler))
        children.append(makeSubtitle("About"))
        children.append(makeText("\(BuildInfo.appName) \(BuildInfo.version)"))
    }

    private func makeThemeButtons(registry: UIRegistry, themeHandler: @escaping (ElementTheme) -> Void) -> RadioButtons {
        let buttons = RadioButtons()
        buttons.header = "Theme"
        for (title, _) in Self.themes {
            buttons.items.append(title)
        }
        buttons.selectedIndex = 0
        buttons.selectionChanged.addHandler { [weak buttons] _, _ in
            guard let buttons else {
                return
            }
            let index = Int(buttons.selectedIndex)
            // The selection is briefly empty while it moves to another button.
            guard Self.themes.indices.contains(index) else {
                return
            }
            themeHandler(Self.themes[index].theme)
        }
        registry.register(buttons, for: .themeButtons)
        return buttons
    }
}
