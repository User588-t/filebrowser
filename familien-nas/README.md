# Familien-NAS (FileBrowser Quantum)

Fotos, Musik und Videos im Heimnetz ansehen und herunterladen.
Gäste öffnen **einen Link** (ohne Anmeldung, nur ansehen und herunterladen).
Nur du meldest dich als `admin` an.

Läuft auf dem Windows-Rechner, an dem die Festplatte hängt. Es geht nichts ins Internet,
nur das Heimnetz (WLAN/LAN) kommt hinein.

## 1. Installieren (einmal)

1. Ordner `familien-nas` auf den NAS-Rechner kopieren.
2. Eigenen Ordner für die Daten anlegen, z. B. `D:\Medien`. **Gäste sehen alles, was darin liegt.**
3. `install.cmd` mit Rechtsklick → **Als Administrator ausführen**.
4. Fragen beantworten (Enter nimmt jeweils den Vorschlag):
   Installationsordner, Datenordner, Ordner für Vorschaubilder, Name des Rechners.
5. Am Ende stehen im Installationsordner (Standard `C:\FamilienNAS`):
   - `Zugangsdaten.txt`: Admin-Passwort (nur für Administratoren lesbar)
   - `Gaeste-Link.txt`: der Link für Gäste

Internet braucht nur die Installation (Download von `filebrowser.exe`, Prüfsumme wird kontrolliert).
Ohne Internet: `filebrowser.exe` (Version v2.1.0-stable) neben `install.cmd` legen, sie wird bevorzugt.

Testlauf ohne Systemänderung: `install.cmd /test` (Eingaben über die Variablen `NAS_TEST_DIR`,
`NAS_TEST_MEDIA`, optional `NAS_TEST_EXE`; Server bindet nur an 127.0.0.1, Port 8095).

## 2. Kurze Adresse

Der Rechner heißt z. B. `NAS`. Dann gilt im Heimnetz: **`http://nas.local`**
(Port 80, daher ohne Zahlen; belegt ein anderes Programm Port 80, nimmt die Installation 8080).

- Windows 10/11, iPhone, Mac und die meisten Android-Handys lösen `.local` auf.
  Manche älteren Android-Versionen nicht. Dort die IP-Adresse benutzen (steht im Router).
- Im Router dem NAS-Rechner eine **feste IP-Adresse** geben, sonst ändert sich die Adresse.
- Der Gäste-Link enthält die kurze Adresse, z. B. `http://nas.local/public/share/<Code>`.
  Der Code am Ende ist zufällig und nicht erratbar. Den Link per Messenger schicken oder als QR-Code drucken.
  Die Datei `Gaeste-Link.url` öffnet ihn auf dem NAS-Rechner.

## 3. Gäste-Link

- Zeigt Kacheln (Galerie), Titel „Familien-NAS", kein Anmelde-Knopf, nur ansehen und herunterladen.
- Anzeigen oder (falls nicht vorhanden) anlegen: `gaeste-link.cmd`
- Neuen Link anlegen: `gaeste-link.cmd /neu`. Danach den alten im Admin-Bereich unter
  **Freigaben** löschen. So sperrst du einen weitergegebenen Link.

## 4. Sprache

Die Oberfläche nimmt die Sprache des Geräts (Deutsch, Russisch, Ukrainisch und weitere).
Voreingestellt ist keine feste Sprache (`locale: ""` in `config.yaml`).

Hinweis: Die offizielle `filebrowser.exe` erkennt ein auf **Ukrainisch** (`uk`) oder Tschechisch (`cs`)
eingestelltes Gerät noch nicht und zeigt dann Englisch. Die Korrektur steckt in diesem Fork
(`frontend/src/i18n/index.ts`), braucht aber einen eigenen Build mit Go. Ukrainisch lässt sich
bis dahin im Profil manuell wählen. Test: `node --disable-warning=ExperimentalWarning tests/check-i18n.mjs`.

## 5. Einstellungen ändern

Alles steht in `config.yaml` im Installationsordner (Kommentare erklären jede Zeile).
Nach einer Änderung neu starten:

```
schtasks /end /tn FamilienNAS
schtasks /run /tn FamilienNAS
```

Pfade immer mit `/` schreiben (`D:/Medien`). Die Vorlage heißt `config.template.yaml`.

- **Anderer Datenordner / neue Platte (1–3 TB):** `path` unter `sources` ändern.
- **Datei-Protokoll:** wer hat was geöffnet oder geladen, 90 Tage (`activity`). Ansicht im Admin-Bereich
  unter Werkzeuge → Aktivität (Oberfläche noch nicht geprüft).
- **Schreibschutz:** `readOnly: true` und die Gäste-Rechte (nur ansehen/herunterladen) sind voreingestellt.
  Gäste können nichts anlegen, hochladen oder löschen (getestet).

## 6. Videos

Vorschaubilder für Videos brauchen `ffmpeg.exe` und `ffprobe.exe` (kostenlos, gyan.dev oder BtbN).
Beide in `<Installationsordner>\ffmpeg\bin` legen und neu starten. Ohne sie funktionieren Videos
trotzdem, nur ohne Vorschaubild.

## 7. Grenzen

- WLAN ist der Engpass: etwa 20–60 MB/s für alle zusammen, per LAN-Kabel bis etwa 110 MB/s.
  Eine USB-Festplatte schafft bei vielen gleichzeitigen Zugriffen etwa 30–80 MB/s.
- Für 35 Gäste gleichzeitig ist das bei Fotos und Musik ausreichend, bei Videos teilen sie sich die Bandbreite.
  Einen Last-Test mit 35 Gästen gibt es noch nicht.
- Der Rechner darf nicht einschlafen (die Installation stellt das ein) und muss im Netzwerk „Privat" sein.

## 8. Entfernen und Probleme

- Entfernen: `uninstall.cmd` als Administrator (Autostart, Firewall-Regel, Programm; Daten bleiben).
- Protokoll des Programms: `logs\nas.log` im Installationsordner.
- Seite nicht erreichbar: läuft `filebrowser.exe` (Task-Manager)? Ist das Netzwerk „Privat"? Gleiches WLAN?
  Test auf dem NAS selbst: `http://127.0.0.1` im Browser.
- Link funktioniert nicht mehr: Hast du ihn im Admin-Bereich gelöscht? Dann `gaeste-link.cmd /neu` ausführen.
