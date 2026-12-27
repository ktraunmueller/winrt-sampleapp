import CWinRT
import WinAppSDK
import WinSDK
import WinUI

// Based on https://github.com/thebrowsercompany/swift-winrt/issues/199#issuecomment-2616882302

extension WinUI.Window {

    /// The window's Win32 handle, for calling Win32 functions. Nil once the window is closed.
    var hwnd: HWND? {
        guard let appWindow else {
            return nil
        }
        return windowHandle(for: appWindow.id)
    }
}

private typealias GetWindowFromWindowId = @convention(c) (__x_ABI_CMicrosoft_CUI_CWindowId, UnsafeMutablePointer<HWND?>?) -> HRESULT

/// The bindings don't include this C function of the Windows App SDK, so it is looked up at runtime.
private let getWindowFromWindowId: GetWindowFromWindowId? = {
    let module = "Microsoft.Internal.FrameworkUdk.dll".withCString(encodedAs: UTF16.self, LoadLibraryW)
    guard let module, let function = GetProcAddress(module, "Windowing_GetWindowFromWindowId") else {
        logError("Windowing_GetWindowFromWindowId is not available")
        return nil
    }
    return unsafeBitCast(function, to: GetWindowFromWindowId.self)
}()

private func windowHandle(for windowId: WinAppSDK.WindowId) -> HWND? {
    var hwnd: HWND?
    guard let getWindowFromWindowId, getWindowFromWindowId(.from(swift: windowId), &hwnd) == S_OK else {
        return nil
    }
    return hwnd
}
