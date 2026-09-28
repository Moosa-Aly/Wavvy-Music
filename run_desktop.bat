@echo off
cd /d "%~dp0"
set "PATH=C:\Users\Moosa\AppData\Local\Programs\nodejs;%PATH%"
echo Starting Wavvy Music (Production Build)...
start "" "node_modules\electron\dist\electron.exe" .
