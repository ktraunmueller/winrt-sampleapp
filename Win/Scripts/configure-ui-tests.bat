@echo off
:: Usage: configure-ui-tests.bat, in the same command prompt as configure.bat.
call "%~dp0configure.bat" debug "-DSAMPLEAPP_BUILD_UI_TESTS=ON"
