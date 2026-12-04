@echo off
rem Double-click to build the app bundle (.aab) for Google Play. Needs the upload key.
powershell -NoProfile -File "%~dp0build_apk.ps1" -Bundle %*
set "code=%errorlevel%"
echo.
if not "%code%"=="0" echo BUILD FAILED
pause
exit /b %code%
