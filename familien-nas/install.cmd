@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Familien-NAS - Installation
cd /d "%~dp0"
set "HERE=%~dp0"

rem ============================================================================
rem  Familien-NAS - Installation (FileBrowser Quantum)
rem
rem  Normal:   Rechtsklick auf install.cmd > "Als Administrator ausfuehren"
rem  Testlauf: install.cmd /test   (keine Systemaenderungen, startet nichts;
rem            Eingaben kommen aus den Variablen NAS_TEST_*, siehe unten)
rem ============================================================================

rem --- Einstellungen ----------------------------------------------------------
set "QUANTUM_VERSION=v2.1.0-stable"
set "QUANTUM_URL=https://github.com/gtsteffaniak/filebrowser/releases/download/%QUANTUM_VERSION%/filebrowser.exe"
set "QUANTUM_SHA256=653637b683be14633d1fa8fb3e79d066a0d048f2fd17a5d8989649b68c57e2b4"
set "TASK_NAME=FamilienNAS"
set "FW_RULE=Familien-NAS"
rem ----------------------------------------------------------------------------

set "TESTMODE=0"
if /i "%~1"=="/test" set "TESTMODE=1"

echo.
echo ============================================================
echo   Familien-NAS - Installation
echo ============================================================
echo.

if "%TESTMODE%"=="1" goto :ask
net session >nul 2>&1
if errorlevel 1 (
  echo FEHLER: Bitte mit Rechtsklick "Als Administrator ausfuehren" starten.
  echo.
  pause
  exit /b 1
)

:ask
rem ---- 1. Fragen ---------------------------------------------------------------
if "%TESTMODE%"=="1" goto :ask_test
set "INSTALL_DIR=C:\FamilienNAS"
set /p "INSTALL_DIR=Installationsordner (Enter = C:\FamilienNAS): "
goto :ask_media

:ask_test
if not defined NAS_TEST_DIR set "NAS_TEST_DIR=%TEMP%\FamilienNAS-Test"
set "INSTALL_DIR=%NAS_TEST_DIR%"
set "MEDIA_DIR=%NAS_TEST_MEDIA%"
set "NAS_NAME=%COMPUTERNAME%"
set "CACHE_DIR=%INSTALL_DIR%\cache"
goto :check_media

:ask_media
set "MEDIA_DIR="
echo.
echo Ordner mit den Daten (Fotos, Musik, Videos). ACHTUNG: Gaeste sehen alles, was
echo in diesem Ordner liegt. Am besten ein eigener Ordner nur fuer das NAS.
set /p "MEDIA_DIR=Datenordner, z. B. D:\Medien: "

:check_media
if not defined MEDIA_DIR goto :media_missing
if not exist "%MEDIA_DIR%\" goto :media_missing
goto :media_ok

:media_missing
if "%TESTMODE%"=="1" (
  echo FEHLER: Datenordner fehlt oder existiert nicht.
  exit /b 2
)
echo   Diesen Ordner gibt es nicht. Bitte noch einmal.
goto :ask_media

:media_ok
if "%MEDIA_DIR:~-1%"=="\" if not "%MEDIA_DIR:~-2%"==":\" set "MEDIA_DIR=%MEDIA_DIR:~0,-1%"
if "%TESTMODE%"=="1" goto :ask_done

for %%I in ("%MEDIA_DIR%") do set "MEDIA_DRIVE=%%~dI"
set "CACHE_DIR=%MEDIA_DRIVE%\FamilienNAS-Cache"
echo.
echo Vorschaubilder brauchen Platz (etwa 5 Prozent der Datenmenge).
set /p "CACHE_DIR=Ordner fuer Vorschaubilder (Enter = %CACHE_DIR%): "


:ask_name
echo.
echo Kurzadresse: Das NAS ist spaeter unter http://NAME.local erreichbar.
echo Empfehlung: NAS  (der Rechner wird dann umbenannt, Neustart noetig).
set "NAS_NAME=%COMPUTERNAME%"
set /p "NAS_NAME=Name des Rechners im Netz (Enter = %COMPUTERNAME%): "
echo %NAS_NAME%| findstr /r /c:"^[A-Za-z0-9][A-Za-z0-9-]*$" >nul
if errorlevel 1 (
  echo   Nur Buchstaben, Ziffern und Bindestrich, ohne Leerzeichen.
  goto :ask_name
)

:ask_done
set "ADMIN_PASS="
set "PORT=80"
set "LISTEN=0.0.0.0"
if "%TESTMODE%"=="1" (
  set "PORT=8095"
  set "LISTEN=127.0.0.1"
) else (
  netstat -ano | findstr /r /c:":80 .*LISTENING" >nul
  if not errorlevel 1 (
    echo.
    echo HINWEIS: Port 80 ist auf diesem Rechner belegt ^(z. B. durch IIS oder Skype^).
    echo Das NAS nimmt stattdessen Port 8080. Die Adresse lautet dann http://%NAS_NAME%.local:8080
    set "PORT=8080"
  )
)
set "EXTERNAL_URL=http://%NAS_NAME%.local"
if not "%PORT%"=="80" set "EXTERNAL_URL=%EXTERNAL_URL%:%PORT%"
set "FFMPEG_DIR=%INSTALL_DIR%\ffmpeg\bin"

echo.
echo ------------------------------------------------------------
echo   Installationsordner : %INSTALL_DIR%
echo   Datenordner         : %MEDIA_DIR%
echo   Vorschaubilder      : %CACHE_DIR%
echo   Gaeste sehen        : alles in diesem Datenordner
echo   Adresse             : %EXTERNAL_URL%
echo ------------------------------------------------------------
if "%TESTMODE%"=="0" (
  echo.
  choice /c JN /n /m "Installation starten? [J/N] "
  if errorlevel 2 exit /b 1
)

rem ---- 2. Ordner und Programm ----------------------------------------------------
echo.
echo [1/8] Ordner anlegen ...
if not exist "%INSTALL_DIR%\" mkdir "%INSTALL_DIR%"
if not exist "%INSTALL_DIR%\logs\" mkdir "%INSTALL_DIR%\logs"
if not exist "%CACHE_DIR%\" mkdir "%CACHE_DIR%"
if not exist "%INSTALL_DIR%\" goto :fail

if "%TESTMODE%"=="0" (
  schtasks /end /tn "%TASK_NAME%" >nul 2>&1
  taskkill /im filebrowser.exe /f >nul 2>&1
)

echo [2/8] Programm bereitstellen ...
if "%TESTMODE%"=="1" if defined NAS_TEST_EXE (
  copy /y "%NAS_TEST_EXE%" "%INSTALL_DIR%\filebrowser.exe" >nul
  goto :exe_ok
)
if exist "%HERE%filebrowser.exe" (
  echo       Eigene filebrowser.exe neben install.cmd gefunden, wird verwendet.
  copy /y "%HERE%filebrowser.exe" "%INSTALL_DIR%\filebrowser.exe" >nul
  goto :exe_ok
)
echo       Lade %QUANTUM_VERSION% von GitHub ...
curl.exe -L --fail --silent --show-error -o "%INSTALL_DIR%\filebrowser.exe.tmp" "%QUANTUM_URL%"
if errorlevel 1 (
  echo FEHLER: Download fehlgeschlagen. Internetverbindung pruefen oder filebrowser.exe
  echo         manuell neben install.cmd legen und die Installation wiederholen.
  goto :fail
)
set "GOT_HASH="
for /f "skip=1 tokens=* delims=" %%H in ('certutil -hashfile "%INSTALL_DIR%\filebrowser.exe.tmp" SHA256') do if not defined GOT_HASH set "GOT_HASH=%%H"
set "GOT_HASH=%GOT_HASH: =%"
if /i not "%GOT_HASH%"=="%QUANTUM_SHA256%" (
  echo FEHLER: Die Pruefsumme der heruntergeladenen Datei stimmt nicht.
  echo         erwartet: %QUANTUM_SHA256%
  echo         erhalten: %GOT_HASH%
  del "%INSTALL_DIR%\filebrowser.exe.tmp" >nul 2>&1
  goto :fail
)
move /y "%INSTALL_DIR%\filebrowser.exe.tmp" "%INSTALL_DIR%\filebrowser.exe" >nul
echo       Pruefsumme stimmt.
:exe_ok
if not exist "%INSTALL_DIR%\filebrowser.exe" goto :fail

rem ---- 3. Konfiguration ---------------------------------------------------------
echo [3/8] Konfiguration schreiben ...
for /f "usebackq" %%P in (`powershell -NoProfile -Command "$b=New-Object byte[] 12;[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b);-join ($b|ForEach-Object{$_.ToString('x2')})"`) do set "ADMIN_PASS=%%P"
if not defined ADMIN_PASS (
  echo FEHLER: Passwort konnte nicht erzeugt werden.
  goto :fail
)

set "CFG_LISTEN=%LISTEN%"
set "CFG_PORT=%PORT%"
set "CFG_EXTERNAL_URL=%EXTERNAL_URL%"
set "CFG_ADMIN_PASSWORD=%ADMIN_PASS%"
set "CFG_MEDIA_DIR=%MEDIA_DIR:\=/%"
set "CFG_CACHE_DIR=%CACHE_DIR:\=/%"
set "CFG_INSTALL_DIR=%INSTALL_DIR:\=/%"
set "CFG_FFMPEG_DIR=%FFMPEG_DIR:\=/%"
set "TPL=%HERE%config.template.yaml"
set "OUTCFG=%INSTALL_DIR%\config.yaml"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:TPL,[Text.Encoding]::UTF8); Get-ChildItem env: | Where-Object { $_.Name -like 'CFG_*' } | ForEach-Object { $t=$t.Replace('@'+$_.Name.Substring(4)+'@',$_.Value) }; [IO.File]::WriteAllText($env:OUTCFG,$t,(New-Object Text.UTF8Encoding $false))"
if errorlevel 1 (
  echo FEHLER: config.yaml konnte nicht geschrieben werden.
  goto :fail
)
findstr /r /c:"@[A-Z_][A-Z_]*@" "%INSTALL_DIR%\config.yaml" | findstr /v /r /c:"^ *#" >nul
if not errorlevel 1 (
  echo FEHLER: In config.yaml sind Platzhalter uebrig geblieben:
  findstr /r /c:"@[A-Z_][A-Z_]*@" "%INSTALL_DIR%\config.yaml" | findstr /v /r /c:"^ *#"
  goto :fail
)

echo [4/8] Hilfsdateien kopieren ...
copy /y "%HERE%start-nas.cmd" "%INSTALL_DIR%\" >nul
copy /y "%HERE%gaeste-link.cmd" "%INSTALL_DIR%\" >nul
copy /y "%HERE%gaeste-link.ps1" "%INSTALL_DIR%\" >nul
copy /y "%HERE%uninstall.cmd" "%INSTALL_DIR%\" >nul
if exist "%HERE%README.md" copy /y "%HERE%README.md" "%INSTALL_DIR%\" >nul

if "%TESTMODE%"=="1" goto :test_done

rem Zugangsdaten nur fuer Administratoren lesbar machen
icacls "%INSTALL_DIR%\config.yaml" /inheritance:r /grant:r "*S-1-5-32-544:F" "*S-1-5-18:F" >nul 2>&1
(
  echo Familien-NAS - Zugangsdaten ^(nur fuer dich, nicht weitergeben^)
  echo.
  echo Admin-Adresse : %EXTERNAL_URL%
  echo Benutzername  : admin
  echo Passwort      : %ADMIN_PASS%
) > "%INSTALL_DIR%\Zugangsdaten.txt"
icacls "%INSTALL_DIR%\Zugangsdaten.txt" /inheritance:r /grant:r "*S-1-5-32-544:F" "*S-1-5-18:F" >nul 2>&1

rem ---- 4. Windows einrichten -----------------------------------------------------
echo [5/8] Firewall: Zugriff aus dem Heimnetz erlauben ^(nur privates Netzwerk^) ...
netsh advfirewall firewall delete rule name="%FW_RULE%" >nul 2>&1
netsh advfirewall firewall add rule name="%FW_RULE%" dir=in action=allow protocol=TCP localport=%PORT% profile=private program="%INSTALL_DIR%\filebrowser.exe" >nul
if errorlevel 1 echo       WARNUNG: Firewall-Regel konnte nicht angelegt werden.

echo [6/8] Automatischer Start mit Windows ...
schtasks /create /tn "%TASK_NAME%" /tr "\"%INSTALL_DIR%\start-nas.cmd\"" /sc onstart /ru SYSTEM /rl highest /f >nul
if errorlevel 1 (
  echo FEHLER: Autostart konnte nicht eingerichtet werden.
  goto :fail
)

echo [7/8] Energiesparen: Rechner soll nicht einschlafen ...
powercfg /change standby-timeout-ac 0 >nul 2>&1
powercfg /change hibernate-timeout-ac 0 >nul 2>&1
rem Deckel zu = nichts tun (Laptop), USB-Platte nicht abschalten
powercfg /setacvalueindex SCHEME_CURRENT SUB_BUTTONS LIDACTION 0 >nul 2>&1
powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 >nul 2>&1
powercfg /setactive SCHEME_CURRENT >nul 2>&1

set "NEED_RESTART=0"
if /i not "%NAS_NAME%"=="%COMPUTERNAME%" (
  echo       Rechner wird in %NAS_NAME% umbenannt ...
  powershell -NoProfile -Command "try { Rename-Computer -NewName $env:NAS_NAME -Force -ErrorAction Stop } catch { exit 1 }"
  if errorlevel 1 (echo       WARNUNG: Umbenennen hat nicht geklappt. Adresse lautet dann http://%COMPUTERNAME%.local) else (set "NEED_RESTART=1")
)

echo [8/8] NAS starten und Gaeste-Link anlegen ...
schtasks /run /tn "%TASK_NAME%" >nul
call "%INSTALL_DIR%\gaeste-link.cmd" /wait

echo.
echo ============================================================
echo   Fertig.
echo ============================================================
echo   Admin-Zugang : %EXTERNAL_URL%   ^(Benutzer admin^)
echo   Passwort     : steht in %INSTALL_DIR%\Zugangsdaten.txt
echo   Gaeste-Link  : steht in %INSTALL_DIR%\Gaeste-Link.txt
echo.
echo   Wichtig:
echo   - Das WLAN/Netzwerk muss in Windows als "Privat" eingestellt sein,
echo     sonst blockiert die Firewall den Zugriff.
echo   - Videos: Fuer Vorschaubilder ffmpeg.exe und ffprobe.exe nach
echo     %FFMPEG_DIR% kopieren ^(siehe README.md^).
echo   - Im Router dem Rechner eine feste IP-Adresse geben.
if "%NEED_RESTART%"=="1" (
  echo.
  echo   NEUSTART NOETIG: Der Rechner heisst erst nach einem Neustart %NAS_NAME%.
)
echo.
pause
exit /b 0

:test_done
echo.
echo [Testlauf] Fertig. Es wurde nichts am System veraendert und nichts gestartet.
echo [Testlauf] config.yaml: %INSTALL_DIR%\config.yaml
exit /b 0

:fail
echo.
echo Die Installation wurde abgebrochen.
if "%TESTMODE%"=="0" pause
exit /b 1
