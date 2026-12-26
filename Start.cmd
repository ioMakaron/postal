@echo off
setlocal
cd /d "%~dp0"
set "GODOT=%~dp0..\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=godot.exe"
if not exist ".godot\global_script_class_cache.cfg" (
    "%GODOT%" --headless --path "%~dp0." --import
    if errorlevel 1 exit /b 1
)
start "" "%GODOT%" --path "%~dp0."