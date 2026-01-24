# CLAUDE.md

Diese Datei dient als Leitfaden für Claude Code (claude.ai/code) bei der Arbeit mit diesem Repository.

## Projektübersicht

**MCI Coaching OS** ist ein browserbasierter Installer für Debian Testing, entwickelt für deutsche Bildungseinrichtungen. Das Projekt basiert auf ODIN (Opinionated Debian Installer) von Robert T. und wurde von Meik Cierpka für den Einsatz in Schulen angepasst.

### Hauptmerkmale

- **Zielgruppe:** Schüler ab 14 Jahren und Lehrkräfte
- **Basis:** Debian Testing (Rolling Release) für aktuellstes KDE Plasma 6
- **Desktop:** KDE Plasma 6 (Wayland)
- **Lokalisierung:** Vollständig deutsch (de_DE.UTF-8)
- **Sicherheit:** LUKS-Verschlüsselung, TPM-Entsperrung, SecureBoot (MOK), UFW-Firewall
- **DSGVO-konform:** Keine Telemetrie, lokale Datenverarbeitung, automatische Sicherheitsupdates
- **Lerneinheiten:** Integrierte Tutorials für Linux, Terminal, Python, Web, Datenbanken, Netzwerke

## Build-Befehle

### Frontend (Vue 3 + Vite)
```bash
cd frontend
npm ci                    # Abhängigkeiten installieren
npm run build             # Produktions-Build (Ausgabe in dist/)
npm run dev               # Entwicklungsserver starten
```

### Backend (Go)
```bash
cd backend
go build -v -ldflags="-s -w" -o opinionated-installer ./cmd/installer/
go test -v ./...          # Alle Tests ausführen
```

### Container-Build (Podman/Docker)
```bash
# Container bauen
podman-compose build

# Container starten
podman-compose up -d

# Status prüfen
podman-compose ps

# Testen
curl http://localhost:5050/login   # Backend (Port 5050)
curl http://localhost:8180/        # Frontend (Port 8180)

# Container stoppen
podman-compose down
```

### ShellCheck (Skript-Validierung)
```bash
# Alle Shell-Skripte prüfen
./scripts/shellcheck-all.sh

# Einzelne Datei prüfen
shellcheck -f gcc installer.sh
```

### Image-Erstellung
```bash
# Erfordert Root-Rechte - DISK Variable am Anfang anpassen!
sudo ./make_image.sh
```

## Architektur

```
┌─────────────────────────────────────┐
│   Benutzeroberfläche                │
├─────────────┬───────────────────────┤
│  Web-GUI    │    TUI-Oberfläche     │
│ (Vue 3)     │   (Go + tview)        │
└──────┬──────┴─────────┬─────────────┘
       │                │
       └────────┬───────┘
                │ HTTP/WebSocket (localhost:5000)
        ┌───────▼────────────────┐
        │   Backend-Service      │
        │   (Go HTTP-Server)     │
        │   Thread-safe Context  │
        │   Input-Validierung    │
        └───────┬────────────────┘
                │ Umgebungsvariablen
        ┌───────▼──────────────┐
        │   installer.sh       │
        │   (Modulare Skripte) │
        └──────────────────────┘
```

### Komponenten-Übersicht

| Komponente | Pfad | Beschreibung |
|------------|------|--------------|
| Backend | `backend/internal/api/` | HTTP-Server mit REST-API, WebSocket, Thread-Safety |
| Backend-Model | `backend/internal/model/` | Datenmodelle und Parsing |
| Backend-TUI | `backend/internal/tui/` | Terminal-Oberfläche mit tview |
| Frontend | `frontend/src/` | Vue 3 Web-GUI mit HTTPS/WSS-Unterstützung |
| Installer-Module | `scripts/installer/modules/` | Modulare Bash-Skripte (00-17) |
| Image-Builder | `scripts/image-builder/modules/` | Modulare Build-Skripte |
| Konfiguration | `installer-files/boot/efi/installer.ini` | Voreinstellungen |
| Lerneinheiten | `installer-files/usr/share/mci-coaching-os/lerneinheiten/` | Bildungsmaterialien |

### Backend-Struktur (Go)

```
backend/
├── cmd/installer/
│   └── main.go              # Einstiegspunkt
└── internal/
    ├── api/
    │   ├── context.go       # Thread-safe Context mit Mutex
    │   ├── handlers.go      # HTTP-Handler mit Input-Validierung
    │   ├── server.go        # Server-Setup, INSTALLER_SCRIPT Whitelist
    │   └── websocket.go     # WebSocket für Log-Streaming
    ├── model/
    │   ├── model.go         # Datenstrukturen
    │   └── model_test.go    # Unit-Tests
    ├── systemd/
    │   └── notify.go        # systemd-Integration
    └── tui/
        ├── tui.go           # Terminal-UI Hauptlogik
        ├── wizard.go        # Installations-Assistent
        └── password.go      # Passwort-Komponente
```

### Installer-Module (Shell)

```
scripts/installer/modules/
├── 00_config.sh       # Konfigurationsvariablen
├── 01_partition.sh    # Partitionierung (GPT, EFI)
├── 02_encryption.sh   # LUKS-Verschlüsselung
├── 03_filesystem.sh   # Btrfs-Subvolumes
├── 04_bootstrap.sh    # Debootstrap
├── 05_sources.sh      # APT-Quellen (Testing)
├── 06_packages.sh     # Paketinstallation
├── 07_bootloader.sh   # systemd-boot, UKI
├── 08_users.sh        # Benutzerverwaltung
├── 09_desktop.sh      # KDE Plasma 6
├── 10_education.sh    # Bildungspakete
├── 11_security.sh     # UFW, Updates
├── 12_cleanup.sh      # Aufräumen
├── 13_ai.sh           # KI-Werkzeuge (Alpaca + Ollama)
├── 14_branding.sh     # Plymouth, WhiteSur Theme, KWin
├── 15_performance.sh  # ZRAM, Sysctl, I/O-Scheduler
├── 16_tools.sh        # MCI-Tools (mci-update, etc.)
└── 17_systemd_services.sh  # Services, AppArmor, Modprobe
```

### Backend-Endpunkte

| Endpunkt | Methode | Beschreibung |
|----------|---------|--------------|
| `/login` | POST | Systeminfo, EFI-Status, Hardware-Erkennung |
| `/block_devices` | GET | Liste verfügbarer Festplatten |
| `/install` | POST | Installation starten (mit Input-Validierung) |
| `/process_status` | GET | Installationsfortschritt abfragen |
| `/process_output` | WS | WebSocket für Echtzeit-Log-Streaming |
| `/download_log` | GET | Installations-Log herunterladen |
| `/clear` | POST | Logs löschen |

### Binary-Unterbefehle
```bash
opinionated-installer backend [-listenPort 5000] [-staticHtmlFolder /pfad/zu/dist]
opinionated-installer tui [-baseUrl http://localhost:5000]
```

## Konfiguration

Voreinstellungen über `installer-files/boot/efi/installer.ini`:

```ini
# Netzwerk
BACK_END_IP_ADDRESS=127.0.0.1    # 0.0.0.0 für Fernzugriff

# Deutsche Lokalisierung
LOCALE=de_DE.UTF-8
TIMEZONE=Europe/Berlin
KEYMAP=de

# Benutzer
USERNAME=schueler
USER_FULL_NAME="MCI Schueler"

# Sicherheit (DSGVO-konform)
DISABLE_LUKS=false               # Verschlüsselung aktiviert
ENABLE_MOK_SIGNED_UKI=true       # SecureBoot-Unterstützung
ENABLE_TPM=true                  # TPM-Entsperrung
ENABLE_POPCON=false              # Keine Telemetrie

# Bildung
ENABLE_LEARNING_UNITS=true       # Lerneinheiten installieren

# Flatpak (für aktuelle Software-Versionen)
ENABLE_FLATHUB=true              # App-Store aktivieren
ENABLE_KDE_FLATPAKS=true         # Optionale KDE-Apps als Flatpak

# KI-Werkzeuge (Alpaca + Ollama)
ENABLE_AI_TOOLS=true             # KI-Oberfläche und lokale KI-Engine
ENABLE_AI_AMD_SUPPORT=false      # AMD ROCm GPU-Beschleunigung
ENABLE_AI_EXTERNAL_ACCESS=true   # API-Zugriff für n8n, eigene Skripte

# Branding und Design
ENABLE_BRANDING=true             # Plymouth, WhiteSur Theme, KWin-Effekte

# Performance-Optimierungen
ENABLE_PERFORMANCE_TUNING=true   # ZRAM, Sysctl, I/O-Scheduler

# MCI-Tools
ENABLE_MCI_TOOLS=true            # Verwaltungs-Tools installieren

# Automatische Installation
AUTO_INSTALL=true                # Für unbeaufsichtigte Installation
```

## MCI-Tools

Integrierte Verwaltungs-Tools für System-Administration:

| Tool | Beschreibung |
|------|--------------|
| `mci-about` | Systeminformationen anzeigen |
| `mci-update` | Intelligentes Update (APT + Flatpak) |
| `mci-cleanup` | System bereinigen und Speicher freigeben |
| `mci-health-check` | System-Diagnose durchführen |
| `mci-security-audit` | Sicherheitsprüfung mit Score |
| `mci-backup` | Verschlüsselte Backups mit restic |
| `mci-zram-setup` | ZRAM-Swap verwalten |

### Systemd-Services

| Service | Typ | Beschreibung |
|---------|-----|--------------|
| `mci-zram.service` | system | ZRAM-Swap beim Start |
| `mci-firstboot.service` | system | Ersteinrichtung (einmalig) |
| `mci-health-monitor.service` | system | Kontinuierliche Überwachung |
| `mci-security-audit.timer` | system | Tägliche Sicherheitsprüfung (03:00) |
| `mci-backup.timer` | user | Automatisches Backup (12:00) |
| `mci-wallpaper-day.timer` | user | Tag-Hintergrund (07:00) |
| `mci-wallpaper-night.timer` | user | Nacht-Hintergrund (20:00) |

### AppArmor-Profile

| Profil | Anwendung |
|--------|-----------|
| `mci-firefox` | Firefox Browser |
| `mci-chromium` | Chromium/Chrome Browser |
| `mci-libreoffice` | LibreOffice Suite |
| `mci-vlc` | VLC Mediaplayer |
| `mci-thunderbird` | Thunderbird E-Mail |
| `mci-ollama` | Ollama KI-Server |

## Testen

### Go-Backend Tests
```bash
cd backend
go test -v ./...
```

Test-Fixtures liegen in `backend/test_data/`.

### ShellCheck für alle Skripte
```bash
./scripts/shellcheck-all.sh
# Erwartet: 0 Fehler, 0 Warnungen
```

### Container-Tests
```bash
podman-compose build && podman-compose up -d
curl -s http://localhost:5050/login | jq .hostname
curl -s -o /dev/null -w "%{http_code}" http://localhost:8180/
```

### VM-Testing mit Libvirt
```bash
# Image erweitern (komprimiert)
truncate -s +500M mci-coaching-os*.img

# VM mit UEFI erstellen, Image als Disk (nicht CD-ROM) anhängen
# Für TPM: swtpm-tools installieren
```

## Technische Entscheidungen

| Technologie | Alternative | Begründung |
|-------------|-------------|------------|
| **Debian Testing** | Stable/Trixie | Aktuellstes KDE Plasma 6, Rolling Release |
| **Btrfs** | ext4, XFS | Subvolumes (@, @home, @swap), Timeshift-kompatibel |
| **systemd-boot** | GRUB | Einfacher, UEFI-nativ, schneller |
| **Dracut** | initramfs-tools | Bessere Btrfs/LUKS-Unterstützung |
| **KDE Plasma 6** | GNOME | Bildungsfreundlich, anpassbar, Wayland |
| **Go + Chi** | Node.js | Statisch kompiliert, Thread-safe, kleine Binary |
| **Vue 3 + Vite** | React | Einfacher für Einsteiger, schnelles HMR |
| **Flatpak** | apt-Pakete | Aktuellere Versionen, Sandbox-Isolation, First-Boot-Installation |

### Flatpak-Strategie

Software wird bevorzugt über Flatpak installiert, wenn möglich:

| Kategorie | Flatpak | apt (System) |
|-----------|---------|--------------|
| **Browser** | Firefox | - |
| **Office** | LibreOffice | - |
| **Grafik** | GIMP, Inkscape | - |
| **Editor** | Geany | - |
| **Datenbank** | DB Browser SQLite | sqlite3 (CLI) |
| **Bildung** | Kalzium | - |
| **KDE-Apps** | Okular (optional) | task-kde-desktop |
| **KI** | Alpaca, Ollama Plugin, AMD ROCm Plugin | - |
| **Python** | - | python3, idle, pip |
| **Terminal** | - | htop, tree, nano, curl, git |

**Begründung:**
- Aktuellere Versionen als in Debian-Repos
- Bessere Sandbox-Isolation (mehr Sicherheit)
- Unabhängig von System-Updates
- Einfache Updates über Discover App-Store

**Implementation:** Flatpaks werden beim ersten Boot über systemd-Services installiert
(siehe `scripts/lib/flatpak.sh` und `mci-flatpak-*.service`).

### Sicherheitsfeatures

- **Input-Validierung:** Regex-basierte Validierung für Gerätepfade, Benutzernamen, Hostnamen
- **Thread-Safety:** `sync.RWMutex` für concurrent WebSocket-Zugriff
- **INSTALLER_SCRIPT Whitelist:** Nur erlaubte Pfade für Installer-Skript
- **HTTPS/WSS Support:** Protokoll-Erkennung im Frontend
- **UFW Firewall:** Standardmäßig aktiviert
- **Automatische Updates:** unattended-upgrades konfiguriert
- **AppArmor-Profile:** Sandboxing für Browser, Office, KI-Services
- **Kernel-Härtung:** ASLR, ptrace-Einschränkung, BPF-Hardening via sysctl
- **Modprobe-Blacklists:** Unsichere Dateisysteme und Protokolle deaktiviert
- **Security-Audit:** Tägliche automatische Sicherheitsprüfung

### Einschränkungen

- **Nur AMD64 + UEFI** - kein Legacy-BIOS-Support
- **Nur KDE Plasma** - keine Desktop-Auswahl (Vereinfachung für Schulen)
- **Gesamte Festplatte** - kein Dual-Boot Support

## Verzeichnisstruktur

```
mci-coaching-os/
├── backend/                        # Go-Backend
│   ├── cmd/installer/main.go       # Einstiegspunkt
│   ├── internal/
│   │   ├── api/                    # HTTP-Server, Handler
│   │   ├── model/                  # Datenmodelle
│   │   ├── systemd/                # systemd-Integration
│   │   └── tui/                    # Terminal-UI
│   ├── Containerfile               # Container-Build
│   └── test_data/                  # Test-Fixtures
├── frontend/                       # Vue.js-Frontend
│   ├── src/
│   │   ├── App.vue                 # Hauptkomponente
│   │   └── components/Password.vue # Passwort-Eingabe
│   ├── Containerfile               # Container-Build
│   └── nginx.conf                  # Nginx-Konfiguration
├── scripts/
│   ├── installer/modules/          # Modulare Installer-Skripte
│   ├── image-builder/modules/      # Modulare Build-Skripte
│   ├── lib/
│   │   ├── common.sh               # Gemeinsame Funktionen
│   │   └── flatpak.sh              # Flatpak-Hilfsfunktionen
│   └── shellcheck-all.sh           # Skript-Validierung
├── installer-files/                # Dateien für das Image
│   ├── boot/efi/installer.ini      # Konfiguration
│   └── usr/share/mci-coaching-os/
│       └── lerneinheiten/          # Bildungsmaterialien
├── installer.sh                    # Haupt-Installationsscript
├── make_image.sh                   # Image-Builder
├── podman-compose.yml              # Container-Orchestrierung
├── README.md                       # Benutzer-Dokumentation
└── CLAUDE.md                       # Diese Datei
```

## Lerneinheiten

```
lerneinheiten/
├── 01-linux-grundlagen/     # Dateisystem, Benutzer, Rechte
├── 02-terminal-basics/      # Befehle, Navigation, Pipes
├── 03-python-einfuehrung/   # Variablen, Schleifen, Funktionen
│   ├── beispiele/           # Übungsdateien
│   └── projekte/            # Größere Projekte
├── 04-webentwicklung/       # HTML, CSS, JavaScript
│   └── beispiele/
│       ├── html/
│       ├── css/
│       └── javascript/
├── 05-datenbanken/          # SQL, SQLite
│   └── beispiele/
└── 06-netzwerke/            # TCP/IP, DNS, HTTP
```

## Für Entwickler

### Code-Kommentare

Alle Code-Kommentare sind auf Deutsch und für Schüler ab 14 Jahren verständlich geschrieben. Sie erklären nicht nur *was* der Code macht, sondern auch *warum*.

### Neue Felder hinzufügen

1. `backend/internal/model/model.go` - Model-Struct erweitern
2. `backend/internal/tui/wizard.go` - TUI-Formular erweitern
3. `frontend/src/App.vue` - Web-GUI erweitern
4. `installer-files/boot/efi/installer.ini` - Standardwert setzen
5. `installer.sh` oder `scripts/installer/modules/*.sh` - Variable verwenden

### ShellCheck-Direktiven

```bash
# shellcheck disable=SC2034  # Variable wird extern verwendet
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus anderem Modul
```

### DSGVO-Hinweise

- Keine personenbezogenen Daten ohne explizite Zustimmung
- ENABLE_POPCON standardmäßig deaktiviert
- Alle Daten werden lokal verarbeitet
- Festplattenverschlüsselung standardmäßig aktiviert

## Repository

- **GitHub:** https://github.com/mci-coaching-team/mci-coaching-os
- **Issues:** https://github.com/mci-coaching-team/mci-coaching-os/issues

## Lizenz

MCI Coaching OS - Copyright (C) 2026 Meik Cierpka
Original ODIN - Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
Siehe <https://www.gnu.org/licenses/> für Details.
