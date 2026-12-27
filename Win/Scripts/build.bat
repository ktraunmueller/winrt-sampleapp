@echo off
:: Usage: build.bat [debug|release|relwithdebinfo], in the same command prompt as configure.bat.
setlocal
set "PRESET=%~1"
if not defined PRESET set "PRESET=debug"
pushd "%~dp0.." || exit /b 1
cmake --build --preset %PRESET%
set "RESULT=%ERRORLEVEL%"
popd
exit /b %RESULT%
