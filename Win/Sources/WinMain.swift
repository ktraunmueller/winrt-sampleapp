import WinSDK

/// The entry point of a GUI app.
///
/// With `/SUBSYSTEM:WINDOWS` (see CMakeLists.txt), Windows doesn't open a console window for the app, and
/// the C runtime calls `wWinMain` instead of the `main` function that `@main` generates.
@_cdecl("wWinMain")
public func wWinMain(_ hInstance: HINSTANCE?, _ hPrevInstance: HINSTANCE?, _ lpCmdLine: PWSTR?, _ nCmdShow: INT32) -> INT32 {
    SampleApp.main()
    return 0
}
