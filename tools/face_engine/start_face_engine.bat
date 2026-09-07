@echo off
rem Lance le service de reconnaissance faciale IronCore.
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
  echo Environnement Python introuvable.
  echo Executez d'abord : python -m venv .venv ^&^& .venv\Scripts\pip install -r requirements.txt
  pause
  exit /b 1
)
".venv\Scripts\python.exe" server.py %*
pause
