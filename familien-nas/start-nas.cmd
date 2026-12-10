@echo off
rem Startet das Familien-NAS. Wird beim Hochfahren von Windows automatisch ausgefuehrt
rem (Aufgabenplanung, Aufgabe "FamilienNAS"). Bei einem Absturz oder wenn die Platte
rem noch nicht bereit ist, wird nach 30 Sekunden neu gestartet.
cd /d "%~dp0"
if not exist "%~dp0logs\" mkdir "%~dp0logs"

:loop
echo %date% %time% Start >> "%~dp0logs\nas.log"
"%~dp0filebrowser.exe" -c "%~dp0config.yaml" --no-input >> "%~dp0logs\nas.log" 2>&1
echo %date% %time% Beendet, neuer Start in 30 Sekunden >> "%~dp0logs\nas.log"
ping -n 31 127.0.0.1 >nul
goto loop
