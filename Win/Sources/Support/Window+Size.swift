import UWP
import WinAppSDK
import WinSDK
import WinUI

extension WinUI.Window {

    /// Resizes the window and centers it on its screen.
    ///
    /// `size` is in device-independent pixels, like all sizes in XAML, while `AppWindow` expects physical pixels.
    func resizeAndCenter(size: SizeInt32) {
        guard let appWindow, let hwnd, let monitor = MonitorFromWindow(hwnd, DWORD(MONITOR_DEFAULTTONEAREST)) else {
            return
        }
        var monitorInfo = MONITORINFO()
        monitorInfo.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
        guard GetMonitorInfoW(monitor, &monitorInfo) else {
            return
        }
        let dpi = Int32(GetDpiForWindow(hwnd))
        let workArea = monitorInfo.rcWork
        let width = min(MulDiv(size.width, dpi, 96), workArea.right - workArea.left)
        let height = min(MulDiv(size.height, dpi, 96), workArea.bottom - workArea.top)
        let frame = RectInt32(x: workArea.left + (workArea.right - workArea.left - width) / 2,
                              y: workArea.top + (workArea.bottom - workArea.top - height) / 2,
                              width: width,
                              height: height)
        do {
            try appWindow.moveAndResize(frame)
        } catch {
            logError("Failed to resize the window: \(error)")
        }
    }
}
