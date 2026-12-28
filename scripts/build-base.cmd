@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-base.ps1" %*
exit /b %ERRORLEVEL%
