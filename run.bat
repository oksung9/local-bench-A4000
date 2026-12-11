@echo off
rem Inkling 2 Mini (A4000) run launcher - runs run.ps1. https://local-bench.xyz (MIT License)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run.ps1" %*
pause
