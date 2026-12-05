---
name: cdp-browser
description: Laden, wenn eine Aufgabe einen echten Browser braucht und statische Abrufe nicht reichen – Webseiten öffnen und bedienen, Inhalte aus JavaScript-Seiten lesen, Screenshots, Konsole und Netzwerk prüfen, z. B. "öffne die Seite", "lies mir das von dieser Website vor", "mach einen Screenshot von", "such auf kleinanzeigen.de". Steuert Google Chrome oder Chromium direkt über das Chrome DevTools Protocol (Programm cdp-browser, ohne weitere Abhängigkeiten). Nicht für reines Abrufen von Text (dafür die Websuche bzw. Abruf-Werkzeuge) und nicht für lokale Dateien.
---

# cdp-browser

Steuert einen echten Chrome über das Chrome DevTools Protocol. `cdp-browser` liegt im `PATH`; nicht `npx` benutzen, das lädt unversioniert aus dem Netz.

**Diese Installation ist Windows-gepatcht (cdp-browser@0.1.5):** Port ist auf **9223** geändert (D5Launcher belegt 9222), `lib/cli.js` nutzt `pathToFileURL` für dynamische Imports. Backup: `lib.bak-0.1.5` im Paketordner. Nach `pnpm add -g cdp-browser` beide Patches erneut anwenden. `CDP_BROWSER_BIN` ist per `setx` globally gesetzt – `start` braucht kein `--browser` mehr (in bereits offenen Shells erst nach Relogin wirksam).

## Regeln

- **Eigenes Profil:** Der Browser nutzt ein abgetrenntes Profil unter `$CDP_BROWSER_BASE_DIR` (`cdp-browser-data/` im Pi-Repo). Logins, die der Nutzer dort einmal von Hand macht, bleiben erhalten.
- **`--copy-profile` nie ohne ausdrückliche Zustimmung.** Es kopiert das echte Chrome-Profil des Nutzers (alle Logins, Cookies, Sitzungen) in die Agent-Umgebung.
- **Keine Zugangsdaten eintippen oder auslesen.** Login macht der Nutzer selbst im sichtbaren Browser (`start` ohne `--headless`). Cookies und Tokens nie ausgeben.
- **Nutzungsbedingungen beachten.** Viele Seiten (z. B. kleinanzeigen.de) verbieten automatisierte Zugriffe und sperren dafür IPs oder Konten. Vor dem Einsatz auf solchen Seiten den Nutzer darauf hinweisen und nur zurückhaltend abfragen (keine Massenabrufe).
- Der Debug-Port ist an `localhost` gebunden und gibt jedem lokalen Prozess volle Kontrolle über den Browser. Nach der Arbeit beenden (siehe unten).
- **Plattformbefehle anpassen.** `pkill` gibt es unter Windows nicht (auch nicht in Git-Bash). Close-Befehle unten sind für Linux/macOS; die Windows-Äquivalente stehen jeweils daneben.

## Ablauf

1. `cdp-browser start` (sichtbarer Browser, nötig für Logins und `pick`). Auf Servern ohne Display: `start --headless`. Sauberer Neustart: `--fresh`.
2. `cdp-browser nav <url> --new` öffnet die Seite in neuem Tab, `cdp-browser wait-network-idle` wartet bis sie geladen ist.
3. Störende Overlays: `cdp-browser dismiss-cookies` (mit `--reject` ablehnen statt zustimmen).
4. Inhalte lesen: `cdp-browser eval '<JavaScript-Ausdruck>'`, z. B. `document.title` oder ein `JSON.stringify` über `querySelectorAll`. Selektoren im sichtbaren Browser mit `pick '<Hinweis>'` vom Nutzer anklicken lassen.
5. Artefakte: `cdp-browser screenshot` (Pfad steht in der Ausgabe, Ergebnisse gehören ins Arbeitsverzeichnis des Nutzers, nicht nach `/tmp`), `cdp-browser logs-tail [--follow]`, `cdp-browser net-summary`.
6. Zum Schluss den Browser beenden, wenn der Nutzer ihn nicht mehr braucht:
   - Linux/macOS: `pkill -f 'remote-debugging-port=9222'`
   - Windows (PowerShell, trifft nur den Agent-Browser; Port 9223):
     ```powershell
     Get-CimInstance Win32_Process -Filter "name='chrome.exe'" |
       Where-Object { $_.CommandLine -match 'remote-debugging-port=922' } |
       ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
     ```

## Befehle

- `start [--headless] [--fresh] [--copy-profile [name]] [--browser <pfad-oder-name>]`
- `nav <url> [--new]`
- `eval '<ausdruck>'`
- `screenshot`
- `pick '<hinweis>'` (nur mit sichtbarem Browser)
- `dismiss-cookies [--reject]`
- `watch` (Hintergrund-Beobachter für Konsole und Netzwerk, startet mit `start`)
- `logs-tail [--file <pfad>] [--follow]`
- `net-summary [--file <pfad>]`
- `wait-network-idle [--timeout <ms>] [--idle-time <ms>] [--max-inflight <n>]`

## Fehlerbehebung

- Verbindung schlägt fehl: `curl -s http://localhost:9223/json/version` prüfen (hier: 9223, nicht 9222 – D5Launcher belegt 9222). Nie fremde Prozesse killen, dem Nutzer melden.
- Browser nicht gefunden: `start --browser <pfad>` – unter Windows **mit Vorwärts-Schrägstrichen** (`C:/Program Files/Google/Chrome/Application/chrome.exe`), das Paket erkennt Backslash-Pfade nicht. Alternativ dauerhaft: `CDP_BROWSER_BIN` (hier bereits per `setx` gesetzt).
- Nach Reinstall des Pakets: Windows-Patches erneut anwenden (Port 9223 + `pathToFileURL`, siehe oben).
- `pkill: command not found` unter Windows: PowerShell-Snippet aus Schritt 6 benutzen.
- Die Seite blockt den Zugriff (Captcha, Sperrseite): nicht umgehen, dem Nutzer melden.
