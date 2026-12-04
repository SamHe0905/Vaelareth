@echo off
cd /d "%~dp0"
where godot >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    start "" godot --editor --path "%~dp0."
) else (
    start "" "%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --editor --path "%~dp0."
)
