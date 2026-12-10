@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Legt den Gaeste-Link an (nur ansehen und herunterladen) oder zeigt den vorhandenen.
rem   gaeste-link.cmd         vorhandenen Link zeigen, sonst einen anlegen
rem   gaeste-link.cmd /neu    zusaetzlich einen NEUEN Link anlegen (alten danach im
rem                           Admin-Bereich unter "Freigaben" loeschen)
rem   gaeste-link.cmd /wait   (von install.cmd) wartet, bis das NAS gestartet ist
set "PSARGS="
if /i "%~1"=="/neu" set "PSARGS=-New"
if /i "%~1"=="/wait" set "PSARGS=-WaitSeconds 120"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0gaeste-link.ps1" %PSARGS%
set "RC=%ERRORLEVEL%"
if "%~1"=="" pause
exit /b %RC%
