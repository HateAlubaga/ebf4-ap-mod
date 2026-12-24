@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\play_mode.ps1" -Mode mod %*
if errorlevel 1 pause
