@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\play_mode.ps1" -Mode vanilla %*
if errorlevel 1 pause
