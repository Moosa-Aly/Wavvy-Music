@echo off
cd /d "%~dp0"
echo Launching Wavvy Music...
start "" "%~dp0dist-release\win-unpacked\Wavvy.exe"
