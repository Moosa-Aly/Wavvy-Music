@echo off
cd /d "%~dp0"
set "PATH=C:\Users\Moosa\AppData\Local\Programs\nodejs;%PATH%"
echo Starting Wavvy Music in Dev Mode (Vite + Electron Hot Reload)...
npm run dev
