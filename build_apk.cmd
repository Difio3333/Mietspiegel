@echo off
rem Double-click to build the APK. Same options as build_apk.ps1.
powershell -NoProfile -File "%~dp0build_apk.ps1" %*
set "code=%errorlevel%"
echo.
if not "%code%"=="0" echo BUILD FAILED
pause
exit /b %code%
