@echo off
rem Inkling 2 Mini (A4000) install launcher - runs install.ps1. https://local-bench.xyz (MIT License)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
pause
