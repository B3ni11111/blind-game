@echo off
rem Double-click to play Echo.
rem .play holds the last version that was checked (tools/release.mjs). Without it: the project as it is.
setlocal
set "GAME=%~dp0."
if exist "%~dp0.play\project.godot" set "GAME=%~dp0.play"
set "EXE="
for %%G in ("%GODOT%" "%USERPROFILE%\Downloads\Godot_v4.5.1-stable_win64.exe\Godot_v4.5.1-stable_win64.exe") do if not defined EXE if exist "%%~G" set "EXE=%%~G"
if not defined EXE for /f "delims=" %%G in ('where godot 2^>nul') do if not defined EXE set "EXE=%%G"
if not defined EXE (
  echo Echo runs on Godot 4.5.1, and it was not found on this computer.
  echo Get it from https://godotengine.org/download/archive/4.5.1-stable and put it on the PATH,
  echo or set GODOT to the full path of the program.
  pause
  exit /b 1
)
if not exist "%GAME%\.godot\imported" (
  echo Getting the game ready. Only the first time, it takes about a minute...
  "%EXE%" --headless --path "%GAME%" --import >nul 2>nul
)
start "" "%EXE%" --path "%GAME%"
