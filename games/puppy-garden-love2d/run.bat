@echo off
rem puppy-garden launcher (Claude). Double-click to run the game.
rem Love2D runs a game by passing the game folder to love.exe.
set "LOVE=%~dp0..\..\bin\love-11.5\love.exe"
if not exist "%LOVE%" (
    echo love.exe not found: %LOVE%
    echo Love2D 11.5 should be in D:\dev\project_agents\bin\love-11.5\
    pause
    exit /b 1
)
rem "%~dp0." = this folder without the trailing backslash
start "" "%LOVE%" "%~dp0."
