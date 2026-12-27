import WinSDK
import WinUI

extension WinUI.Window {

    /// Makes the title bar light or dark. Windows draws it, so it doesn't follow the theme of the window's content.
    func applyTitleBarTheme(_ theme: ElementTheme) {
        var isDark = WindowsBool(theme == .dark)
        let result = DwmSetWindowAttribute(hwnd, DWORD(DWMWA_USE_IMMERSIVE_DARK_MODE.rawValue), &isDark,
                                           DWORD(MemoryLayout<WindowsBool>.size))
        if result != S_OK {
            logError("Failed to set the title bar theme: \(result)")
        }
    }
}
