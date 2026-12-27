@echo off
:: Usage: run-ui-tests.bat [filter], after build-ui-tests.bat. The filter is a regular expression.
:: The tests move the mouse pointer. Don't use the computer while they run.
setlocal
pushd "%~dp0.." || exit /b 1
build\SampleAppUITests.exe %*
set "RESULT=%ERRORLEVEL%"
popd
exit /b %RESULT%
