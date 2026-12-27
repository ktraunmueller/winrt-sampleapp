import UWP
import WinUI

/// The commands of the main menu, handled by the window.
enum MenuCommand: Hashable {
    case exit
    case showPage(PageID)
    case about
}

/// Creates the menu bar. `handler` is called for each command that the user chooses.
func makeMainMenu(registry: UIRegistry, handler: @escaping (MenuCommand) -> Void) -> MenuBar {

    func makeItem(_ title: String, command: MenuCommand, shortcutKey: UWP.VirtualKey? = nil) -> MenuFlyoutItem {
        let item = MenuFlyoutItem()
        item.text = title
        if let shortcutKey {
            // The menu shows the shortcut next to the title.
            let accelerator = KeyboardAccelerator()
            accelerator.key = shortcutKey
            accelerator.modifiers = .control
            item.keyboardAccelerators.append(accelerator)
        }
        item.click.addHandler { _, _ in
            handler(command)
        }
        registry.register(item, for: .menuItem(command))
        return item
    }

    func makeMenu(_ title: String, items: [MenuFlyoutItem]) -> MenuBarItem {
        let menu = MenuBarItem()
        menu.title = title
        for item in items {
            menu.items.append(item)
        }
        return menu
    }

    let menuBar = MenuBar()
    menuBar.items.append(makeMenu("File", items: [makeItem("Exit", command: .exit, shortcutKey: .q)]))
    menuBar.items.append(makeMenu("View", items: PageID.allCases.map {
        makeItem($0.title, command: .showPage($0), shortcutKey: $0.shortcutKey)
    }))
    menuBar.items.append(makeMenu("Help", items: [makeItem("About \(BuildInfo.appName)", command: .about)]))
    return menuBar
}
