cmake_minimum_required(VERSION 3.29)
project(SampleApp VERSION 0.1.0 LANGUAGES C RC Swift)

# CMake appends the clang depfile flags to the llvm-rc command as well, and llvm-rc rejects them.
set(CMAKE_DEPFILE_FLAGS_RC "")

# Names shown in the executable's version info and in the app package.
set(APP_DISPLAY_NAME "Swift Sample App")
set(APP_DESCRIPTION "A WinUI 3 sample app written in Swift")
set(APP_COMPANY "SampleApp Dev")
# Identifies the package together with the publisher. Windows treats a package with another name as a different app.
set(APP_PACKAGE_NAME "SampleApp")
# Must match the subject of the certificate that signs the package.
set(APP_PUBLISHER "CN=SampleApp Dev")

if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(AMD64|x86_64)$")
    set(APP_ARCHITECTURE "x64")
elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(ARM64|aarch64)$")
    set(APP_ARCHITECTURE "arm64")
else()
    message(FATAL_ERROR "Unsupported architecture: ${CMAKE_SYSTEM_PROCESSOR}")
endif()

# -- winrt-monorepo: the Swift bindings for WinUI, the Windows App SDK and Win2D --
cmake_path(SET WINRT_MONOREPO_DEFAULT_DIR NORMALIZE "${CMAKE_CURRENT_SOURCE_DIR}/../../winrt-monorepo")
set(WINRT_MONOREPO_DIR "${WINRT_MONOREPO_DEFAULT_DIR}" CACHE PATH "Location of the winrt-monorepo checkout")
if(NOT EXISTS "${WINRT_MONOREPO_DIR}/CMakeLists.txt")
    message(FATAL_ERROR
        "winrt-monorepo not found at ${WINRT_MONOREPO_DIR}. Clone it next to this repository:\n"
        "  git clone https://github.com/ktraunmueller/winrt-monorepo.git \"${WINRT_MONOREPO_DEFAULT_DIR}\"\n"
        "or pass its location with -DWINRT_MONOREPO_DIR=<path>."
    )
endif()

find_program(POWERSHELL_EXECUTABLE NAMES pwsh powershell REQUIRED)

set(CMAKE_STATIC_LIBRARY_PREFIX "lib")

# Debug
set(CMAKE_Swift_FLAGS_DEBUG
    "-DDEBUG -Onone -g -use-ld=lld -diagnostic-style=llvm -Xlinker /DEBUG:FULL -Xlinker -debug:dwarf"
)
set(CMAKE_C_FLAGS_DEBUG "-g -Og")

# Release
set(CMAKE_Swift_FLAGS_RELEASE
    "-O -whole-module-optimization -use-ld=lld -Xlinker /INCREMENTAL:NO"
)
set(CMAKE_C_FLAGS_RELEASE "-O3 -DNDEBUG")

# RelWithDebInfo
set(CMAKE_Swift_FLAGS_RELWITHDEBINFO
    "-O -g -debug-info-format=codeview -whole-module-optimization -use-ld=lld -diagnostic-style=llvm -Xlinker /DEBUG:FULL"
)
set(CMAKE_C_FLAGS_RELWITHDEBINFO "-g -O2 -DNDEBUG")

# Only the bindings that the app links are built.
add_subdirectory("${WINRT_MONOREPO_DIR}" "${CMAKE_BINARY_DIR}/winrt-monorepo-build" EXCLUDE_FROM_ALL)

# For the app and its tests. The bindings don't compile in Swift 6 mode, so they set their own language mode.
set(CMAKE_Swift_LANGUAGE_VERSION 6)

# -- SampleCore: the platform-independent part of the app --
add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../Core" "${CMAKE_BINARY_DIR}/Core-build")

# -- Generated files --
set(APP_ICON "${CMAKE_CURRENT_SOURCE_DIR}/Resources/Assets/App.ico")
configure_file(Resources/AppxManifest.xml.in "${CMAKE_BINARY_DIR}/AppxManifest.xml" @ONLY)
configure_file(Resources/App.rc.in "${CMAKE_BINARY_DIR}/App.rc" @ONLY)
configure_file(Sources/BuildInfo.swift.in "${CMAKE_BINARY_DIR}/Generated/BuildInfo.swift" @ONLY)
set_source_files_properties("${CMAKE_BINARY_DIR}/App.rc" PROPERTIES OBJECT_DEPENDS "${APP_ICON}")

# -- SampleApp.exe --
file(GLOB_RECURSE APP_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/Sources/*.swift")
add_executable(SampleApp
    ${APP_SOURCES}
    "${CMAKE_BINARY_DIR}/App.rc"
    "${CMAKE_BINARY_DIR}/Generated/BuildInfo.swift"
)
set_target_properties(SampleApp PROPERTIES Swift_MODULE_NAME SampleApp)
set(APP_LIBRARIES
    SampleCore
    CWinRT
    UWP
    Win2D
    WinAppSDK
    WindowsFoundation
    WinUI
    dwmapi
    user32
)
target_link_libraries(SampleApp PRIVATE ${APP_LIBRARIES})
# A GUI app without a console window. Its entry point is wWinMain, see WinMain.swift.
target_link_options(SampleApp PRIVATE -Xlinker /SUBSYSTEM:WINDOWS)

# -- Runtime files next to SampleApp.exe --
set(WIN2D_DLL "${WINRT_MONOREPO_DIR}/swift-win2d/Sources/Win2D/NativeBinaries/runtimes/win-${APP_ARCHITECTURE}/native/Microsoft.Graphics.Canvas.dll")
# Staging takes a few seconds, so it only runs when one of its inputs changes.
file(GLOB APP_ASSETS CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/Resources/Assets/*")
set(RUNTIMES_STAMP "${CMAKE_BINARY_DIR}/Runtimes.stamp")
add_custom_command(
    OUTPUT "${RUNTIMES_STAMP}"
    COMMAND "${POWERSHELL_EXECUTABLE}" -NoProfile -ExecutionPolicy Bypass
        -File "${CMAKE_CURRENT_SOURCE_DIR}/Scripts/copy-runtimes.ps1"
        -Architecture "${APP_ARCHITECTURE}"
        -BuildFolder "${CMAKE_BINARY_DIR}"
        -WinRTMonorepo "${WINRT_MONOREPO_DIR}"
        -Win2DLibrary "${WIN2D_DLL}"
    COMMAND "${CMAKE_COMMAND}" -E touch "${RUNTIMES_STAMP}"
    DEPENDS
        "${CMAKE_CURRENT_SOURCE_DIR}/../THIRD_PARTY_NOTICES.md"
        "${CMAKE_CURRENT_SOURCE_DIR}/Scripts/copy-runtimes.ps1"
        "${CMAKE_CURRENT_SOURCE_DIR}/Scripts/stage-windows-app-sdk.ps1"
        "${CMAKE_CURRENT_SOURCE_DIR}/Scripts/windows-sdk-tools.ps1"
        "${CMAKE_CURRENT_SOURCE_DIR}/Resources/SampleApp.exe.manifest"
        "${CMAKE_BINARY_DIR}/AppxManifest.xml"
        "${WINRT_MONOREPO_DIR}/swift-windowsappsdk/projections.json"
        "${WIN2D_DLL}"
        ${APP_ASSETS}
    COMMENT "Staging the Windows App SDK and Win2D runtimes"
    VERBATIM
)
add_custom_target(Runtimes DEPENDS "${RUNTIMES_STAMP}")
add_dependencies(SampleApp Runtimes)

# -- UI tests --
option(SAMPLEAPP_BUILD_UI_TESTS "Add the SampleAppUITests target" OFF)
if(SAMPLEAPP_BUILD_UI_TESTS)
    enable_testing()
    add_subdirectory(Tests/UITests)
endif()
