@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Familien-NAS - Deinstallation
cd /d "%~dp0"
set "TASK_NAME=FamilienNAS"
set "FW_RULE=Familien-NAS"

echo.
echo Familien-NAS wird entfernt: Autostart, Firewall-Regel, laufendes Programm.
echo Deine Daten (Fotos, Musik, Videos) werden NICHT angeruehrt.
echo.

net session >nul 2>&1
if errorlevel 1 (
  echo FEHLER: Bitte mit Rechtsklick "Als Administrator ausfuehren" starten.
  pause
  exit /b 1
)

choice /c JN /n /m "Fortfahren? [J/N] "
if errorlevel 2 exit /b 1

schtasks /end /tn "%TASK_NAME%" >nul 2>&1
schtasks /delete /tn "%TASK_NAME%" /f >nul 2>&1
taskkill /im filebrowser.exe /f >nul 2>&1
netsh advfirewall firewall delete rule name="%FW_RULE%" >nul 2>&1
echo Autostart, Firewall-Regel und Programm sind entfernt.

echo.
echo Der Installationsordner enthaelt config.yaml, Zugangsdaten, Gaeste-Links und
echo die Datenbank. Die Vorschaubilder liegen getrennt im Cache-Ordner.
echo   %~dp0
choice /c JN /n /m "Installationsordner jetzt loeschen? [J/N] "
if errorlevel 2 goto :done

set "NASDIR=%~dp0"
set "NASDIR=%NASDIR:~0,-1%"
cd /d "%TEMP%"
start "" /min cmd /c ping -n 4 127.0.0.1 ^>nul ^& rd /s /q "%NASDIR%"
echo Der Ordner wird in wenigen Sekunden geloescht.

:done
echo.
pause
exit /b 0
