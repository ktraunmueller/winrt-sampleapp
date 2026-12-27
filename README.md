# Swift Sample App for Windows

A small native Windows app written entirely in Swift. It uses WinUI 3, and is meant as a starting point for your own
app, or to look up how something is done. There is no C++, C# or XAML in it: the user interface is built in Swift code.

<img src="Docs/screenshot.png" width="800" alt="The sample app, showing a task list next to its navigation pane">

It shows how to:

- build a WinUI 3 app with CMake, including the icon, version info, and no console window
- set up a window with a menu bar, navigation, keyboard shortcuts, Mica, and light and dark theme
- use common controls and dialogs, and draw with Win2D
- keep the app's logic in a separate library that doesn't depend on Windows, with unit tests
- write in-process UI tests that use real mouse and keyboard input
- package the app as an MSIX that needs neither Swift nor the Windows App SDK on the user's computer

The Swift bindings for the Windows APIs come from [winrt-monorepo](https://github.com/ktraunmueller/winrt-monorepo).

## Credits

This sample exists thanks to [The Browser Company](https://github.com/thebrowsercompany). They created
[swift-winrt](https://github.com/thebrowsercompany/swift-winrt), the tool that generates Swift bindings for the Windows
Runtime, as well as the bindings themselves, and made all of it freely available.

`winrt-monorepo` is a reorganized and since then modified copy of their now archived projects
[swift-cwinrt](https://github.com/thebrowsercompany/swift-cwinrt),
[swift-windowsfoundation](https://github.com/thebrowsercompany/swift-windowsfoundation),
[swift-uwp](https://github.com/thebrowsercompany/swift-uwp),
[swift-windowsappsdk](https://github.com/thebrowsercompany/swift-windowsappsdk),
[swift-winui](https://github.com/thebrowsercompany/swift-winui) and
[swift-win2d](https://github.com/thebrowsercompany/swift-win2d).

This is an independent project, which is neither affiliated with nor endorsed by The Browser Company.

## Prerequisites

- Windows 10 version 1809 or later, or Windows 11
- [Swift for Windows](https://www.swift.org/install/windows/)
- Visual Studio 2022 or its Build Tools, with the C++ build tools for your processor (x64 or ARM64) and a Windows 11 SDK
- [CMake](https://cmake.org) 3.29 or later, and [Ninja](https://ninja-build.org)

The sample was tested with a development version of Swift 6.4.4, CMake 4.0, Ninja 1.12 and Windows 11 on x64. The build
is set up for ARM64 as well.

Set the environment variable `SWIFT_TOOLCHAIN_PATH` to the `usr` folder of your Swift toolchain, for example
`C:\Swift\Toolchains\6.4.0+Asserts\usr`. For the UI tests, `SDKROOT` must be set too, which the Swift installer does.

## Build and run

Clone both repositories next to each other:

```bat
git clone https://github.com/ktraunmueller/winrt-monorepo.git
git clone https://github.com/ktraunmueller/winrt-sampleapp.git
```

Then open an **x64 Native Tools Command Prompt for VS 2022** (on ARM64: **ARM64 Native Tools**), and run:

```bat
cd winrt-sampleapp\Win
Scripts\configure.bat
Scripts\build.bat
build\SampleApp.exe
```

The first build takes several minutes, because it compiles all of the bindings, and the build folder grows to about 2 GB.
It also downloads the Windows App SDK from NuGet, and the NuGet command line tool if you don't have it. Later builds only
compile what has changed.

Both scripts accept `debug` (the default), `release` or `relwithdebinfo`, e.g. `Scripts\build.bat release`. All of them
use the same build folder, so configure again when you switch. `Scripts\clean.bat` deletes the build folder.

If `winrt-monorepo` is somewhere else, configure with `cmake --preset debug -DWINRT_MONOREPO_DIR=<path>`. The sample was
last tested with its commit `bc3224f`.

### Visual Studio Code

Start VS Code from the same command prompt, with `code .` in the `Win` folder. The tasks configure and build the app, and
*Debug SampleApp* starts it in the debugger. This requires the extension *LLDB DAP*.

An app without a console can't print anything. `logError` writes to the debugger's output instead. Without a debugger, you
can see it in [DebugView](https://learn.microsoft.com/sysinternals/downloads/debugview).

### WinDbg, WPR/WPA

The `relwithdebinfo` build is optimized like a release build, and writes its debug info to `build\SampleApp.pdb`, in the
format of Windows' own tools. They can therefore show the functions and source lines of the Swift code:

- [WinDbg](https://learn.microsoft.com/windows-hardware/drivers/debugger/), for example to examine crash dumps
- Windows Performance Recorder and Analyzer (WPR and WPA), to find out where the app spends its time.
  [Profiling Swift Applications on Windows with WPR and WPA](https://compositorapp.com/blog/2026-04-30/WPA/) describes how,
  and how to get the symbols of the Swift runtime as well.

A PDB only matches the build it was created with, so keep the one of each version that you distribute. `make-msix.ps1`
saves it next to the package. The `debug` build is
meant for LLDB instead: its debug info is in the DWARF format, and its PDB only contains the names of the functions.

## How it fits together

```
Core/                   the app's logic: no user interface, no Windows
  Sources/SampleCore/   TaskList (the rules), ProgressChart (the layout of the chart)
  Tests/
Win/                    the Windows app
  CMakeLists.txt
  Resources/            icons, version info, manifests
  Scripts/              build, runtime files, packaging
  Sources/
    WinMain.swift       the entry point
    SampleApp.swift     the application object
    MainWindow.swift    the window, its navigation and commands
    MainMenu.swift
    UIRegistry.swift    gives access to controls by key
    Pages/              one file per page
    Support/            helpers without knowledge of the app
  Tests/UITests/
```

As a rule of thumb, code belongs in `Core` if a Mac version of the app would need it too. That also makes it easy to test.

### Adding a macOS app

`Core` is also a Swift package, so an app for macOS can use it as it is. Create the app in a folder `Mac` next to `Win`, and
add `../Core` as a local package dependency. Its views then use `TaskList` and `ProgressChart` like the pages in `Win` do.
The package hasn't been tested on macOS yet.

## Tests

### Unit Tests

The unit tests of `Core` need neither `winrt-monorepo` nor CMake:

```bat
cd Core
swift test --no-parallel
```

### UI Tests

The UI tests open the app's real windows. They move the mouse pointer and press keys, so don't use the computer while
they run, which takes a few seconds. In the `Win` folder:

```bat
Scripts\configure-ui-tests.bat
Scripts\build-ui-tests.bat
Scripts\run-ui-tests.bat
```

To run only some of them, pass a part of their name, e.g. `Scripts\run-ui-tests.bat Theme`. The tests find controls through
the window's `UIRegistry`, so register a control there if a test needs it.

## Packaging

These commands create a signed package in `Win\.installer`. Run them in the `Win` folder. The `relwithdebinfo` build is as
fast as a release build, and its PDB lets you analyze crash dumps from your users later.

```bat
Scripts\configure.bat relwithdebinfo
Scripts\build.bat relwithdebinfo
powershell -ExecutionPolicy Bypass -File Scripts\generate-certificate.ps1
powershell -ExecutionPolicy Bypass -File Scripts\make-msix.ps1
```

`generate-certificate.ps1` creates a certificate for development in your personal certificate store. Windows only installs
the package if it trusts this certificate. To test the package on a computer, open `SampleApp.cer`, choose *Install
Certificate*, *Local Machine*, and place it in the store *Trusted People*. Remove it when you are done, because until then
Windows trusts everything that is signed with it. Never ask your users to do this.

To distribute an app, use a certificate from a certificate authority. Set `APP_PUBLISHER` in `CMakeLists.txt` to its
subject, configure and build again, and pass its thumbprint with `make-msix.ps1 -CertificateThumbprint <thumbprint>`.

## Making it your own

1. Rename the files `SampleApp.swift` and `SampleApp.exe.manifest`, and replace `SampleApp` with your app's name in all
   files in `Win`. Use only letters and digits.
2. In `Win/CMakeLists.txt`, set the version and the `APP_…` names.
3. Replace `Win/Resources/Icon512.png` with your icon. To create the other sizes from it, run
   `powershell -ExecutionPolicy Bypass -File Scripts\generate-icon-assets.ps1`.
4. Delete the build folder with `Scripts\clean.bat`, then configure and build.

`SampleCore` can keep its name, or you replace it in the same way in `Core` and `Win`.

## Good to know

These are things that are hard to find out from an error message.

- **`SampleApp.exe` needs certain files next to it.** The build puts the DLLs of the Windows App SDK and Win2D there, and
  `SampleApp.exe.manifest`, which tells Windows which DLL contains which class. Copying only the `.exe` doesn't work.
- **"Class not registered"** means that a class is missing in this manifest, or that its DLL is missing. The classes of
  Win2D are listed in `Resources/SampleApp.exe.manifest`. Those of the Windows App SDK are added by the build.
- **Capture `self` weakly in event handlers.** Otherwise the control and its handler keep each other alive. Win2D's canvas
  also needs to be released explicitly, see `DrawingPage.releaseCanvas()`.
- **Use WinUI only on the main thread.** The app is compiled in Swift 6 mode, but the bindings don't mark the classes of
  WinUI as `@MainActor`, so the compiler doesn't reliably find mistakes.

## License

[MIT](LICENSE)

The bindings and the libraries that the app is distributed with have their own licenses, see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). The build already puts them next to the `.exe` and into the package.
