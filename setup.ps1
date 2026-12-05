#Requires -Version 5.1
<#
  pi-setup: richtet eine identische pi-Coding-Agent-Umgebung auf Windows ein.
  - installiert git, Node.js (LTS) und pnpm per winget
  - setzt Windows-Defender-Ausnahmen für die betroffenen Pfade/Prozesse
  - installiert pi + globale Tools per pnpm
  - deployed die Pi-Konfiguration aus .\config nach %USERPROFILE%\.pi\agent
  - installiert die pi-Extensions exakt laut package-lock.json (npm)
  Anmeldung (API-Keys): nach dem Setup in pi /login ausführen.
#>

$ErrorActionPreference = 'Stop'

# --- Versionen (identisch zur Referenzinstallation) ---
$PiVersion        = '1.8.0'
$GlobalPackages   = @(
    "@earendil-works/pi-coding-agent@$PiVersion",
    "@charmland/pi-hyper-provider@0.4.3",
    "cdp-browser@0.1.5"
)

# --- 1) Als Administrator neu starten (nötwig für Defender + winget MachineScope) ---
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Starte mit Administrator-Rechten neu..." -ForegroundColor Yellow
    Start-Process powershell.exe -Verb RunAs -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`""
    )
    exit
}

$Root    = Split-Path -Parent $PSCommandPath
$Agent   = Join-Path $env:USERPROFILE '.pi\agent'

# --- 2) Refresh PATH (neue Shell, damit winget-Installationen sichtbar werden) ---
function Update-SessionPath {
    $env:Path = @([Environment]::GetEnvironmentVariable('Path','Machine'),
                  [Environment]::GetEnvironmentVariable('Path','User'),
                  (Join-Path $env:LOCALAPPDATA 'pnpm')) -join ';'
}

# --- 3) winget + Basis-Tools ---
if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    throw "winget nicht gefunden. Bitte 'App-Installer' aus dem Microsoft Store installieren, dann erneut ausführen."
}

function Ensure-WingetPackage([string]$Id) {
    Write-Host "winget: $Id" -ForegroundColor Cyan
    winget install --id $Id -e --silent --accept-source-agreements --accept-package-agreements | Out-Null
    if ($LASTEXITCODE -notin 0, -1978335189) {  # -1978335189 = bereits installiert
        Write-Warning "winget $Id lieferte Exitcode $LASTEXITCODE (evtl. schon installiert oder Upgrade nötig)."
    }
}

Ensure-WingetPackage 'Git.Git'
Ensure-WingetPackage 'OpenJS.NodeJS.LTS'   # aktueller LTS-Release
Ensure-WingetPackage 'pnpm.pnpm'
Update-SessionPath

foreach ($cmd in 'git','node','npm','pnpm') {
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) { throw "$cmd nach Installation nicht im PATH." }
}
Write-Host ("Versionen: node {0}, npm {1}, pnpm {2}, git {3}" -f `
    (node -v), (npm -v), (pnpm -v).Trim(), (git --version)) -ForegroundColor Green

# --- 4) Windows Defender Ausnahmen (Node/pnpm/pi werden sonst gern geblockt oder verlangsamt) ---
function Add-DefenderException([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    $prefs = Get-MpPreference
    if ($prefs.ExclusionPath -notcontains $Path) {
        Add-MpPreference -ExclusionPath $Path
        Write-Host "Defender-Ausnahme (Pfad): $Path"
    }
}
try {
    foreach ($p in $Agent,
                   (Join-Path $env:LOCALAPPDATA 'pnpm'),
                   "$env:ProgramFiles\nodejs") { Add-DefenderException $p }
    foreach ($proc in 'node.exe','pnpm.exe','git.exe') {
        if ((Get-MpPreference).ExclusionProcess -notcontains $proc) {
            Add-MpPreference -ExclusionProcess $proc
            Write-Host "Defender-Ausnahme (Prozess): $proc"
        }
    }
} catch {
    Write-Warning "Defender-Ausnahmen nicht gesetzt ($($_.Exception.Message)) - z.B. wenn ein anderer AV aktiv ist. Manuell prüfen, falls pi sich merkwürdig verhält."
}

# --- 5) pnpm-Home einrichten + globale Tools ---
pnpm setup --force | Out-Null
Update-SessionPath
Write-Host "Installiere pi + globale Tools..." -ForegroundColor Cyan
pnpm add -g $GlobalPackages
if ($LASTEXITCODE) { throw "pnpm add -g fehlgeschlagen." }

# --- 6) Konfiguration deployen ---
New-Item -ItemType Directory -Force -Path $Agent,
    (Join-Path $Agent 'extensions'), (Join-Path $Agent 'skills'), (Join-Path $Agent 'npm') | Out-Null

if (Test-Path (Join-Path $Agent 'settings.json')) {
    Copy-Item (Join-Path $Agent 'settings.json') (Join-Path $Agent 'settings.json.pre-setup.bak') -Force
    Write-Host "Bestehende settings.json gesichert -> settings.json.pre-setup.bak" -ForegroundColor Yellow
}

Copy-Item (Join-Path $Root 'config\settings.json')     $Agent -Force
Copy-Item (Join-Path $Root 'config\models-store.json') $Agent -Force
Copy-Item (Join-Path $Root 'config\extensions') (Join-Path $Agent 'extensions') -Recurse -Force
Copy-Item (Join-Path $Root 'config\skills')     (Join-Path $Agent 'skills')     -Recurse -Force
Copy-Item (Join-Path $Root 'config\npm\package.json'),
          (Join-Path $Root 'config\npm\package-lock.json') (Join-Path $Agent 'npm') -Force
Write-Host "Konfiguration nach $Agent deployed." -ForegroundColor Green

# --- 7) pi-Extensions exakt laut Lockfile (pi nutzt npm in diesem Ordner) ---
Push-Location (Join-Path $Agent 'npm')
try { npm install --no-audit --no-fund } finally { Pop-Location }
if ($LASTEXITCODE) { throw "npm install der pi-Extensions fehlgeschlagen." }

# --- 8) Fertig ---
Update-SessionPath
Write-Host @"

Setup fertig.
  1. Neues Terminal oeffnen (PATH-Aenderungen).
  2. pi starten und API-Key anmelden:  /login   (Provider: hyper)
  3. Prüfen: pi --version   (sollte $PiVersion sein)
Hinweis: auth.json (API-Keys) wird bewusst NICHT aus dem Repository kopiert.
"@ -ForegroundColor Green
