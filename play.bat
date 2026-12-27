@echo off
rem Double-click to play Echo.
rem tools\play.mjs first puts the newest version that loads into .play, and that is what starts.
setlocal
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
set "SAID=1"
where node >nul 2>nul
if errorlevel 1 (
  echo Node.js was not found, so the newest version cannot be prepared. Starting the one from before.
  goto play
)
node "%~dp0tools\play.mjs" "%EXE%"
set "SAID=%errorlevel%"
if "%SAID%"=="2" (
  pause
  exit /b 1
)
:play
set "GAME=%~dp0."
if exist "%~dp0.play\project.godot" set "GAME=%~dp0.play"
if not exist "%GAME%\.godot\imported" (
  echo Getting the game ready. Only the first time, it takes about a minute...
  "%EXE%" --headless --path "%GAME%" --import >nul 2>nul
)
start "" "%EXE%" --path "%GAME%"
if not "%SAID%"=="0" pause
