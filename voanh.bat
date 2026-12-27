@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul
title GUMP 2027 - Installation
cd /d "%~dp0"
set "APP_DIR=%~dp0"
set "LOG=%APP_DIR%gump-install.log"
call :log "Démarrage de GUMP 2027"

where python >nul 2>&1
if not errorlevel 1 (
  set "PYTHON=python"
  goto :python_ready
)
where py >nul 2>&1
if not errorlevel 1 (
  set "PYTHON=py -3"
  goto :python_ready
)

echo Python est introuvable.
where winget >nul 2>&1
if errorlevel 1 (
  echo Winget est introuvable. Installez Python depuis https://www.python.org/downloads/ puis relancez voanh.bat.
  pause
  exit /b 1
)
set /p "INSTALL_PYTHON=Installer Python avec winget ? (O/N) "
if /i not "!INSTALL_PYTHON!"=="O" (
  pause
  exit /b 1
)
winget install --id Python.Python.3.12 -e --accept-package-agreements --accept-source-agreements
where python >nul 2>&1
if not errorlevel 1 (
  set "PYTHON=python"
  goto :python_ready
)
where py >nul 2>&1
if not errorlevel 1 (
  set "PYTHON=py -3"
  goto :python_ready
)
echo Python est installé mais pas encore dans le PATH. Fermez puis relancez ce fichier.
pause
exit /b 1

:python_ready
call :log "Python disponible"
if not exist ".venv\Scripts\python.exe" (
  %PYTHON% -m venv .venv
  if errorlevel 1 goto :error
)
set "VENV_PYTHON=%APP_DIR%.venv\Scripts\python.exe"

if not exist "app\main.py" (
  call :log "Téléchargement de l'application"
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $zip='gump2027.zip'; Invoke-WebRequest -Uri 'https://github.com/LaurentVoanhcool/gump2027/archive/refs/heads/main.zip' -OutFile $zip; Expand-Archive -Path $zip -DestinationPath '.' -Force; $src=Get-ChildItem -Directory | Where-Object { $_.Name -like 'gump2027-*' } | Select-Object -First 1; Copy-Item (Join-Path $src.FullName '*') -Destination '.' -Recurse -Force; Remove-Item $zip -Force; Remove-Item $src.FullName -Recurse -Force"
  if errorlevel 1 goto :error
)

call :log "Installation des dépendances"
"%VENV_PYTHON%" -m pip install --upgrade pip
"%VENV_PYTHON%" -m pip install -r requirements.txt
if errorlevel 1 goto :error

call :log "Vérification des mises à jour"
"%VENV_PYTHON%" scripts\update.py
if errorlevel 1 goto :error

call :log "Démarrage du serveur local"
start "GUMP 2027 Server" /min "%VENV_PYTHON%" -m uvicorn app.main:app --host 127.0.0.1 --port 8000
set /a ATTEMPTS=0
:wait_health
powershell -NoProfile -Command "try { $r=Invoke-WebRequest -Uri 'http://127.0.0.1:8000/health' -UseBasicParsing -TimeoutSec 2; exit 0 } catch { exit 1 }"
if not errorlevel 1 goto :open_browser
set /a ATTEMPTS+=1
if !ATTEMPTS! geq 30 goto :server_error
timeout /t 1 >nul
goto :wait_health

:open_browser
start "" "http://127.0.0.1:8000"
echo GUMP 2027 est démarré sur http://127.0.0.1:8000
pause
exit /b 0

:server_error
echo Le serveur local ne répond pas. Consultez la fenêtre GUMP 2027 Server.
pause
exit /b 1

:error
call :log "Erreur pendant l'installation"
echo Une erreur est survenue. Consultez %LOG%.
pause
exit /b 1

:log
echo %date% %time% %~1 >> "%LOG%"
goto :eof
