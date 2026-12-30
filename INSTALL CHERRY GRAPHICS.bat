@echo off
REM  Double click this to install Cherry Graphics and start the game.
REM  It runs "Cherry Graphics\Setup.ps1", which is plain text you can read.
if not exist "%~dp0Cherry Graphics\Setup.ps1" goto unzip
start "" /min powershell -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Cherry Graphics\Setup.ps1"
exit /b
:unzip
echo Unzip the whole Cherry Graphics zip first: right click it and pick Extract All.
echo Then double click this file in the folder it makes.
pause
