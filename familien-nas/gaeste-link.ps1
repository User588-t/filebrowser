# Legt den Gaeste-Link an (nur ansehen und herunterladen) oder zeigt den vorhandenen.
# Gestartet ueber gaeste-link.cmd. Liest Port, Adresse und Admin-Passwort aus config.yaml.
param(
  [string]$ConfigPath = (Join-Path $PSScriptRoot 'config.yaml'),
  [string]$SourceName = 'Familien-NAS',   # muss zum Namen der Quelle in config.yaml passen
  [string]$Title = 'Familien-NAS',        # neutral: wird nur einmal gespeichert, alle Geraete sehen ihn gleich
  [int]$WaitSeconds = 0,
  [switch]$New
)
$ErrorActionPreference = 'Stop'

function Get-ConfigValue([string]$text, [string]$key) {
  $m = [regex]::Match($text, '(?m)^\s+' + [regex]::Escape($key) + ':\s*"?([^"\r\n#]*?)"?\s*(#.*)?$')
  if (-not $m.Success) { throw "In config.yaml fehlt der Eintrag '$key'." }
  return $m.Groups[1].Value.Trim()
}

try {
  $cfg  = [IO.File]::ReadAllText($ConfigPath, [Text.Encoding]::UTF8)
  $port = Get-ConfigValue $cfg 'port'
  $user = Get-ConfigValue $cfg 'adminUsername'
  $pass = Get-ConfigValue $cfg 'adminPassword'
  $ext  = (Get-ConfigValue $cfg 'externalUrl').TrimEnd('/')
  if (-not $ext) { $ext = "http://localhost:$port" }
  $local = "http://127.0.0.1:$port"

  # 1. Anmelden (Server braucht beim Start einen Moment)
  $token = $null
  $deadline = (Get-Date).AddSeconds($WaitSeconds)
  do {
    try {
      $token = Invoke-RestMethod -Method Post -Uri "$local/api/auth/login?username=$([uri]::EscapeDataString($user))" `
        -Headers @{ 'X-Password' = [uri]::EscapeDataString($pass) } -UseBasicParsing -TimeoutSec 10
    } catch {
      if ((Get-Date) -ge $deadline) { throw }
      Start-Sleep -Seconds 3
    }
  } while (-not $token)
  $auth = @{ Authorization = "Bearer $token" }

  # 2. Vorhandenen Link suchen
  $link = $null
  if (-not $New) {
    $all = Invoke-RestMethod -Uri "$local/api/share/list" -Headers $auth -UseBasicParsing -TimeoutSec 20
    $link = @($all) | Where-Object { $_.title -eq $Title -and $_.shareType -eq 'normal' -and -not $_.expire } | Select-Object -First 1
  }

  # 3. Sonst anlegen
  if (-not $link) {
    $emoji = [char]::ConvertFromUtf32(0x1F4F7) + ' ' + [char]::ConvertFromUtf32(0x1F3B5) + ' ' + [char]::ConvertFromUtf32(0x1F3AC)
    $body = @{
      source             = $SourceName
      path               = '/'
      shareType          = 'normal'
      title              = $Title
      description        = $emoji          # Foto, Note, Film: sprachneutral
      viewMode           = 'grid'          # Kacheln mit Vorschaubildern
      disableLoginOption = $true           # kein Anmelde-Knopf fuer Gaeste
      quickDownload      = $true
      allowCreate        = $false
      allowModify        = $false
      allowDelete        = $false
      allowReplacements  = $false
    } | ConvertTo-Json
    $link = Invoke-RestMethod -Method Post -Uri "$local/api/share" -Headers $auth -UseBasicParsing -TimeoutSec 30 `
      -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body))
    $what = 'neu angelegt'
  } else {
    $what = 'bereits vorhanden'
  }

  $url = "$ext/public/share/$($link.hash)"
  [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'Gaeste-Link.txt'), "$url`r`n", (New-Object Text.UTF8Encoding $false))
  [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'Gaeste-Link.url'), "[InternetShortcut]`r`nURL=$url`r`n", [Text.Encoding]::ASCII)

  Write-Host ''
  Write-Host "Gaeste-Link ($what):"
  Write-Host "  $url"
  Write-Host ''
  Write-Host "  Gespeichert in: $(Join-Path $PSScriptRoot 'Gaeste-Link.txt')"
  Write-Host '  Gaeste sehen nur an und laden herunter, ohne Anmeldung.'
  Write-Host '  Sperren: Admin-Bereich > Freigaben > Link loeschen.'
  exit 0
} catch {
  Write-Host ''
  Write-Host "FEHLER beim Gaeste-Link: $($_.Exception.Message)"
  Write-Host 'Laeuft das NAS? Protokoll: logs\nas.log'
  exit 1
}
