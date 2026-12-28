@echo off
REM ====================================================================
REM  CHERRY GRAPHICS - MOTION BLUR ON
REM
REM  Copies two shader files from "blur" into the game:
REM  bloom_down_fs.dxil and composite_fs.dxil.
REM
REM  It does NOT download anything, change Windows settings, ask for admin,
REM  or touch anything outside your Dirt Town folder.
REM  This is plain text: right click it and pick Edit to read it.
REM ====================================================================
setlocal

REM  HERE is this folder. S is the game's own shaders folder.
set "HERE=%~dp0"
set "S=%~dp0..\shaders"

REM  Stop if this folder is not inside the Dirt Town folder.
if not exist "%S%\terrain_fs.dxil" goto nogame
if not exist "%~dp0..\dirttown.exe" goto nogame
if not exist "%HERE%backup\composite_fs.dxil" goto first

REM  Copy the two files.
copy /Y "%HERE%blur\*.dxil" "%S%\" >nul || goto fail
echo Motion blur is ON. Restart the game.
goto end

:first
echo Run "Graphics ON.bat" first.
goto end
:nogame
echo Put the whole "Cherry Graphics" folder inside your "Dirt Town" folder, next to dirttown.exe, then try again.
goto end
:fail
echo Could not copy the files. Close the game and try again.
goto end
:end
pause
exit /b
