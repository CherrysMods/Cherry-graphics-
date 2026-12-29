@echo off
REM  Puts the game's own shaders back, without the overlay.
REM  All it does is copy files from "backup" into the game's "shaders" folder.
setlocal
set "HERE=%~dp0"
set "SAVED="
set "SIZE="
if exist "%HERE%backup\game size.txt" set /p SAVED=<"%HERE%backup\game size.txt"
for %%F in ("%HERE%..\dirttown.exe") do set "SIZE=%%~zF"
if not defined SAVED goto nobackup
if not "%SAVED%"=="%SIZE%" goto changed
copy /Y "%HERE%backup\*.dxil" "%HERE%..\shaders\" >nul
del "%HERE%my settings.txt" 2>nul
echo Done. The game's own graphics are back. Restart the game.
goto end
:nobackup
echo Nothing to put back. The overlay has not been used yet.
goto end
:changed
echo The game has updated since the backup was made, so nothing was changed.
echo In Steam: right click Dirt Town, Properties, Installed Files, Verify integrity of game files.
:end
pause
