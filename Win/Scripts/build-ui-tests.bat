@echo off
:: Usage: build-ui-tests.bat, in the same command prompt as configure-ui-tests.bat.
setlocal
pushd "%~dp0.." || exit /b 1
cmake --build --preset debug --target SampleAppUITests
set "RESULT=%ERRORLEVEL%"
popd
exit /b %RESULT%
