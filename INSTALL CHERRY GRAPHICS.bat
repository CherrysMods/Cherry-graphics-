@echo off
REM  Double click this to install Cherry Graphics and start the game.
REM  It runs "Cherry Graphics\Setup.ps1", which is plain text you can read.
if not exist "%~dp0Cherry Graphics\Setup.ps1" goto unzip
start "" /min powershell -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Cherry Graphics\Setup.ps1"
exit /b
:unzip
echo.
echo   Nearly! The zip is still zipped.
echo.
echo   1. Close this window.
echo   2. Right click the Cherry Graphics zip and pick Extract All.
echo   3. Double click INSTALL CHERRY GRAPHICS in the folder that opens.
echo.
pause
