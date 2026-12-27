import WinSDK

/// Sends mouse and keyboard input through Windows, as if it came from the user. Tests use it through `UITestWindow`,
/// which makes sure that the input doesn't go to another app.
enum UITestInput {

    /// Moves the mouse pointer to `point`, in screen pixels.
    static func movePointer(to point: POINT) throws {
        var move = mouseInput(MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK)
        // Positions range from 0 to 65535 across all displays.
        let width = max(Int64(GetSystemMetrics(SM_CXVIRTUALSCREEN)) - 1, 1)
        let height = max(Int64(GetSystemMetrics(SM_CYVIRTUALSCREEN)) - 1, 1)
        move.mi.dx = LONG(Int64(point.x - GetSystemMetrics(SM_XVIRTUALSCREEN)) * 65535 / width)
        move.mi.dy = LONG(Int64(point.y - GetSystemMetrics(SM_YVIRTUALSCREEN)) * 65535 / height)
        try send([move])
    }

    /// Clicks at the current position of the mouse pointer.
    static func click() throws {
        try send([mouseInput(MOUSEEVENTF_LEFTDOWN), mouseInput(MOUSEEVENTF_LEFTUP)])
    }

    /// Presses and releases a key, while holding Ctrl if `control` is true.
    static func press(_ key: Int32, control: Bool) throws {
        var inputs = [keyboardInput(key), keyboardInput(key, isRelease: true)]
        if control {
            inputs.insert(keyboardInput(VK_CONTROL), at: 0)
            inputs.append(keyboardInput(VK_CONTROL, isRelease: true))
        }
        try send(inputs)
    }

    private static func mouseInput(_ flags: Int32) -> INPUT {
        var input = INPUT()
        input.type = DWORD(INPUT_MOUSE)
        input.mi.dwFlags = DWORD(flags)
        return input
    }

    private static func keyboardInput(_ key: Int32, isRelease: Bool = false) -> INPUT {
        var input = INPUT()
        input.type = DWORD(INPUT_KEYBOARD)
        input.ki.wVk = WORD(key)
        input.ki.dwFlags = isRelease ? DWORD(KEYEVENTF_KEYUP) : 0
        return input
    }

    private static func send(_ inputs: [INPUT]) throws {
        var inputs = inputs
        let sentCount = SendInput(UINT(inputs.count), &inputs, Int32(MemoryLayout<INPUT>.size))
        guard sentCount == inputs.count else {
            throw UITestError("Windows blocked the input (error \(GetLastError()))")
        }
    }
}
