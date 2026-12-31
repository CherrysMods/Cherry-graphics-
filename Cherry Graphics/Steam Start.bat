@echo off
REM  Steam runs this when you press Play, if you put it in Launch Options.
REM  It opens the overlay, waits until your settings are on, then starts the
REM  game. "Bypass" only lets that one script run. It changes no settings.
title Dirt Town
del "%~dp0ready.txt" >nul 2>nul
start "" /min powershell -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Overlay.ps1" -WithGame
set N=0
:wait
if exist "%~dp0ready.txt" goto go
set /a N+=1
if %N% GEQ 20 goto go
ping -n 2 127.0.0.1 >nul
goto wait
:go
del "%~dp0ready.txt" >nul 2>nul
%*
