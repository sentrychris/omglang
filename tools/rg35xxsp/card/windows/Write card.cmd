@echo off
rem Writes OMG OS for the RG35XXSP to the empty micro SD card in I:
cd /d "%~dp0"
if not exist "%~dp0card.img" (
  echo Please extract the whole zip file first, then open "Write card" in the folder.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0write-card.ps1"
echo.
pause
