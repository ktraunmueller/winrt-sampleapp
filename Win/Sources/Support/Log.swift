import WinSDK

/// Writes to the debugger output, since a GUI app has no console. View it in a debugger or with DebugView.
func logError(_ message: String) {
    (message + "\n").withCString(encodedAs: UTF16.self) {
        OutputDebugStringW($0)
    }
}

/// Runs `body` and logs the error if it throws, for calls that aren't expected to fail.
func logErrors(_ action: String, _ body: () throws -> Void) {
    do {
        try body()
    } catch {
        logError("Failed to \(action): \(error)")
    }
}
