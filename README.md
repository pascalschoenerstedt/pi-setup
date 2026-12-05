# pi-setup

Identische [pi](https://github.com/badlogic/pi-mono)-Coding-Agent-Umgebung (Windows) aus diesem Repository aufsetzen.

Das Setup-Skript installiert **git, Node.js (LTS) und pnpm per winget**, setzt **Windows-Defender-Ausnahmen**, installiert **pi + globale Tools per pnpm** und deployed die **Pi-Konfiguration** (Settings, Models, Extensions-Konfiguration, Skills, Extensions-Lockfile) nach `%USERPROFILE%\.pi\agent`.

## Inhalt

| Pfad | Zweck |
|---|---|
| `setup.ps1` | Komplette Installation (einmalig ausführen) |
| `config/settings.json` | Pi-Settings (Provider, Modelle, Paketliste) |
| `config/models-store.json` | Modellkatalog des hyper-Providers |
| `config/npm/package.json` + `package-lock.json` | Pi-Extensions exakt versionsgetreu (npm-Lockfile) |
| `config/extensions/` | Konfigurationen der Extensions (z. B. pi-rtk-optimizer) |
| `config/skills/` | Eigene Skills (z. B. cdp-browser) |

Nicht im Repo (bewusst): `auth.json` (API-Keys), `sessions/`, `node_modules/` — siehe `.gitignore`.

## Neuen Windows-PC einrichten

### 1. Repo holen

Zuerst git installieren (falls noch nicht vorhanden), z. B. per winget in PowerShell:

```powershell
winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements
```

Danach **neues PowerShell-Fenster öffnen** (PATH) und klonen:

```powershell
git clone https://github.com/pascalschoenerstedt/pi-setup.git
cd pi-setup
```

Ganz ohne git — Repository als ZIP laden und entpacken:

```powershell
Invoke-WebRequest -Uri "https://github.com/pascalschoenerstedt/pi-setup/archive/refs/heads/main.zip" -OutFile "$env:TEMP\pi-setup.zip"
Expand-Archive "$env:TEMP\pi-setup.zip" -DestinationPath "$env:TEMP\pi-setup"
cd "$env:TEMP\pi-setup\pi-setup-main"
```

### 2. Setup ausführen

Normales PowerShell-Fenster reicht — das Skript elevation sich selbst auf Administrator:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

Falls Windows meldet „Herunterladungen blockiert“: Datei-Rechtsklick → Eigenschaften → **„Zulassen“** (Mark-of-the-Web entfernen), dann erneut ausführen.

### 3. Nach dem Setup

1. **Neues Terminal öffnen** (PATH wird aktualisiert).
2. `pi` starten, dann `/login` → Provider **hyper** mit API-Key anmelden.
3. Prüfen: `pi --version` (sollte 1.8.0 sein), `pi` lädt alle Extensions aus dem Repo.

## Updates der Umgebung

- **Konfiguration geändert** (Settings, Skills, Extension-Configs): ins Repo committen; auf anderen PCs `git pull` + `setup.ps1` erneut ausführen (ist idempotent, sichert vorhandene `settings.json` als `.pre-setup.bak`).
- **Neue Extension-Version**: `pi update`/Settings anpassen, dann `config/npm/package*.json` zurück ins Repo kopieren.

## Windows Defender

`setup.ps1` setzt Ausnahmen für:

- Pfade: `%USERPROFILE%\.pi`, `%LOCALAPPDATA%\pnpm`, `%ProgramFiles%\nodejs`
- Prozesse: `node.exe`, `pnpm.exe`, `git.exe`

Grund: ohne Ausnahmen blockiert/verlangsamt Defender häufig Node-Installationen und pi-Prozesse (Scans von `node_modules`, Realtime-Delays). Die Änderungen nur laufen, wenn Defender aktiv ist — bei Drittanbieter-AV schlägt der Block fehl und wird als Warnung gemeldet.

## GitHub-Repository anlegen (einmalig)

```powershell
cd C:\Users\pasca\pi-setup
git init -b main
git add .
git commit -m "Initial: pi setup + config"
# Repo auf github.com/neu anlegen (private empfohlen), dann:
git remote add origin https://github.com/pascalschoenerstedt/pi-setup.git
git push -u origin main
```
