@echo off
REM ====================================================================
REM  CHERRY GRAPHICS - TURN THE GRAPHICS ON
REM
REM  1. Checks your game is the version this was made for.
REM  2. Copies your original shader files into the "backup" folder.
REM  3. Copies the new shader files from the "on" folder into the game.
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

REM  The 30 shader files this mod swaps.
set "FILES=bloom_down_fs.dxil clod_fs.dxil clump_vs.dxil composite_fs.dxil"
set "FILES=%FILES% fxaa_fs.dxil grain_fs.dxil grain_vs.dxil grass_fs.dxil"
set "FILES=%FILES% grass_tuft_fs.dxil grass_vs.dxil mesh_fade_fs.dxil mesh_fs.dxil"
set "FILES=%FILES% mesh_paint_fade_fs.dxil mesh_paint_fs.dxil outline_fs.dxil part_fade_fs.dxil"
set "FILES=%FILES% part_fs.dxil rock_fs.dxil sheet_fs.dxil skin_tex_fade_fs.dxil"
set "FILES=%FILES% skin_tex_fs.dxil sky_fs.dxil terrain_culvert_fs.dxil terrain_fs.dxil"
set "FILES=%FILES% terrain_fs_sheet.dxil tree_fade_fs.dxil tree_fs.dxil water_fs.dxil"
set "FILES=%FILES% water_patch_culvert_fs.dxil water_patch_fs.dxil"

REM  STEP 1: check the version. Each line is a file, then the sizes it may
REM  be: the game's own first, then this mod's. Any other size means your
REM  game is a different version, so it stops and changes nothing.
set BAD=
call :chk "bloom_down_fs.dxil" 8092 9736
call :chk "clod_fs.dxil" 22324 168488
call :chk "clump_vs.dxil" 19772 16320
call :chk "composite_fs.dxil" 10420 15476
call :chk "fxaa_fs.dxil" 9024 9256
call :chk "grain_fs.dxil" 19680 163576
call :chk "grain_vs.dxil" 20580 17312
call :chk "grass_fs.dxil" 21584 79460
call :chk "grass_tuft_fs.dxil" 21692 37608
call :chk "grass_vs.dxil" 33796 30720
call :chk "mesh_fade_fs.dxil" 74844 164072
call :chk "mesh_fs.dxil" 73164 161380
call :chk "mesh_paint_fade_fs.dxil" 78360 170908
call :chk "mesh_paint_fs.dxil" 76700 168188
call :chk "outline_fs.dxil" 12220 77936 75476
call :chk "part_fade_fs.dxil" 73612 161592
call :chk "part_fs.dxil" 72660 160256
call :chk "rock_fs.dxil" 75988 159620
call :chk "sheet_fs.dxil" 94716 324048
call :chk "skin_tex_fade_fs.dxil" 75020 164088
call :chk "skin_tex_fs.dxil" 73388 161412
call :chk "sky_fs.dxil" 10912 19380
call :chk "terrain_culvert_fs.dxil" 114348 366956
call :chk "terrain_fs.dxil" 112924 364344
call :chk "terrain_fs_sheet.dxil" 114888 367716
call :chk "tree_fade_fs.dxil" 81160 162784
call :chk "tree_fs.dxil" 79492 159984
call :chk "water_fs.dxil" 20480 16636
call :chk "water_patch_culvert_fs.dxil" 19256 15372
call :chk "water_patch_fs.dxil" 18024 14184
if defined BAD goto version

REM  STEP 2: back up your original files. A backup already there is kept.
if not exist "%HERE%backup" mkdir "%HERE%backup"
for %%F in (%FILES%) do if not exist "%HERE%backup\%%F" copy /Y "%S%\%%F" "%HERE%backup\" >nul

REM  Stop here if any backup is missing.
for %%F in (%FILES%) do if not exist "%HERE%backup\%%F" goto fail

REM  STEP 3: copy the new files into the game.
copy /Y "%HERE%on\*.dxil" "%S%\" >nul || goto fail
echo Cherry Graphics is ON. Restart the game.
goto end

:version
echo Your Dirt Town is a different version to the one this was made for.
echo Nothing was changed. Ask Cherry for a new one.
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

REM  Used by step 1: compares one file's size with the sizes given.
:chk
set "Z="
for %%F in ("%S%\%~1") do set "Z=%%~zF"
if "%Z%"=="%2" exit /b
if "%Z%"=="%3" exit /b
if "%Z%"=="%4" exit /b
set BAD=1
exit /b
