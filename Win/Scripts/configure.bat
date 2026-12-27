@echo off
:: Usage: configure.bat [debug|release|relwithdebinfo] ["<CMake option>"], in an x64 Native Tools Command Prompt,
:: or on ARM64 in an ARM64 Native Tools Command Prompt.
setlocal
set "PRESET=%~1"
if not defined PRESET set "PRESET=debug"
if not defined SWIFT_TOOLCHAIN_PATH (
    echo SWIFT_TOOLCHAIN_PATH is not set. It must point to the usr folder of the Swift toolchain.
    exit /b 1
)
set "TARGET=x64"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "TARGET=arm64"
:: A plain Developer Command Prompt targets x86 by default, which only fails later with a linker error.
if /i not "%VSCMD_ARG_TGT_ARCH%"=="%TARGET%" (
    echo The Visual C++ environment for %TARGET% is not set up. Run this script in the %TARGET% Native Tools Command Prompt.
    exit /b 1
)
pushd "%~dp0.." || exit /b 1
cmake --preset %PRESET% %2
set "RESULT=%ERRORLEVEL%"
popd
exit /b %RESULT%
