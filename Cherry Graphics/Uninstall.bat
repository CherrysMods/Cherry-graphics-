@echo off
REM  Takes Cherry Graphics out: closes the overlay, puts the game's own
REM  shaders back, then deletes the Cherry Graphics folders and zip.
REM  It deletes nothing else.
setlocal
if "%~1"=="GO" goto go
if not exist "%~dp0Overlay.ps1" goto wrong
if not exist "%~dp0..\dirttown.exe" goto wrong
tasklist | find /i "dirttown.exe" >nul && goto running
echo.
echo   This removes Cherry Graphics and puts the normal graphics back.
echo.
echo   (Put a line in Steam's Launch Options with an older version? Clear it too.)
echo.
set "A="
set /p "A=  Type Y and press Enter: "
if not defined A exit /b
set "A=%A:~0,1%"
if /i not "%A%"=="Y" exit /b
REM  A folder cannot be deleted by a file inside it, so carry on from a copy.
for %%G in ("%~dp0..") do set "GAME=%%~fG"
copy /Y "%~f0" "%TEMP%\cherry_uninstall.bat" >nul
cd /d "%TEMP%"
start "Cherry Graphics" "%TEMP%\cherry_uninstall.bat" GO
exit

:go
if not defined GAME exit /b
if not exist "%GAME%\dirttown.exe" exit /b
if not exist "%GAME%\Cherry Graphics\Overlay.ps1" exit /b
set "CG=%GAME%\Cherry Graphics"
REM  Close the overlay if it is open. This looks only for "Overlay.ps1" from a
REM  Cherry Graphics folder and leaves every other program alone.
powershell -NoProfile -Command "Remove-Item -LiteralPath ([Environment]::GetFolderPath('Desktop') + '\Dirt Town - Cherry Graphics.lnk') -ErrorAction SilentlyContinue; Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'powershell.exe' -and $_.ProcessId -ne $PID -and $_.CommandLine -like '*Cherry Graphics*Overlay.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
ping -n 3 127.0.0.1 >nul

if not exist "%CG%\backup\*.dxil" goto delete
set "SAVED="
set "SIZE="
if exist "%CG%\backup\game size.txt" set /p SAVED=<"%CG%\backup\game size.txt"
for %%F in ("%GAME%\dirttown.exe") do set "SIZE=%%~zF"
if not "%SAVED%"=="%SIZE%" goto changed
copy /Y "%CG%\backup\*.dxil" "%GAME%\shaders\" >nul
set "BAD="
for %%F in ("%CG%\backup\*.dxil") do call :same "%%~fF" "%GAME%\shaders\%%~nxF"
if defined BAD goto fail
echo   The normal graphics are back.
:delete
rd /s /q "%CG%"
if exist "%GAME%\Cherry Graphics Staging 5\Overlay.ps1" rd /s /q "%GAME%\Cherry Graphics Staging 5"
if exist "%GAME%\Cherry Graphics.zip" del "%GAME%\Cherry Graphics.zip"
if exist "%GAME%\Install Cherry overlay.bat" del "%GAME%\Install Cherry overlay.bat"
REM  The live update helper, only if it is the Cherry one.
if exist "%GAME%\WinPixEventRuntime.dll" findstr /m "CherryGraphicsLive" "%GAME%\WinPixEventRuntime.dll" >nul 2>nul && del "%GAME%\WinPixEventRuntime.dll"
if exist "%GAME%\INSTALL CHERRY GRAPHICS.bat" del "%GAME%\INSTALL CHERRY GRAPHICS.bat"
if exist "%CG%" goto stuck
echo   Cherry Graphics is gone.
echo.
pause
exit
:same
if not "%~z1"=="%~z2" set BAD=1
exit /b
:changed
echo   The game has updated since these files were saved, so the old ones were not put back.
echo   In Steam: right click Dirt Town, Properties, Installed Files, Verify integrity of game files.
echo   That puts the normal graphics back.
set "A="
set /p "A=  Delete Cherry Graphics now? Type Y and press Enter: "
if not defined A exit /b
set "A=%A:~0,1%"
if /i "%A%"=="Y" goto delete
exit /b
:fail
echo   Could not put the normal graphics back, so nothing was deleted. Close the game and try again.
pause
exit /b
:stuck
echo   Some files are still in use. Restart your PC and run this again, or delete the folder by hand.
pause
exit /b
:running
echo   Dirt Town is open. Close it first, then run this again.
pause
exit /b
:wrong
echo   Run this from the Cherry Graphics folder inside your Dirt Town folder.
pause
