# CLAUDE.md

Diese Datei dient als Leitfaden für Claude Code (claude.ai/code) bei der Arbeit mit diesem Repository.

## Projektübersicht

**MCI Coaching OS** ist ein browserbasierter Installer für Debian Testing, entwickelt für deutsche Bildungseinrichtungen. Das Projekt basiert auf ODIN (Opinionated Debian Installer) von Robert T. und wurde von Meik Cierpka für den Einsatz in Schulen angepasst.

### Hauptmerkmale
- **Zielgruppe:** Schüler ab 14 Jahren und Lehrkräfte
- **Desktop:** KDE Plasma 6 (Wayland)
- **Lokalisierung:** Vollständig deutsch (de_DE.UTF-8)
- **Sicherheit:** LUKS-Verschlüsselung, TPM-Entsperrung, SecureBoot (MOK)
- **DSGVO-konform:** Keine Telemetrie ohne Zustimmung, lokale Datenverarbeitung
- **Lerneinheiten:** Integrierte Tutorials für Linux, Terminal, Python, Web, Datenbanken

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
go build -v -ldflags="-s -w" -o opinionated-installer    # Produktions-Build
go test -v                                                # Tests ausführen
```

### Kombinierter Build
```bash
# Aus internal-tools/build-compiled-components.sh
cd frontend && npm i && npm run build
cd ../backend && CGO_ENABLED=0 go build -v -ldflags="-s -w" -o opinionated-installer
```

### Image-Erstellung
```bash
# Erfordert Root-Rechte - DISK und andere Variablen am Anfang des Scripts anpassen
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
        └───────┬────────────────┘
                │ Umgebungsvariablen
        ┌───────▼──────────────┐
        │   installer.sh       │
        │   (Bash-Script)      │
        └──────────────────────┘
```

### Komponenten-Übersicht

| Komponente | Pfad | Beschreibung |
|------------|------|--------------|
| Backend | `backend/*.go` | HTTP-Server mit REST-API und WebSocket für Log-Streaming; enthält TUI mit tview |
| Frontend | `frontend/src/` | Vue 3 Web-GUI mit Installations-Assistent |
| Installer | `installer.sh` | Haupt-Installationsscript (~1500 Zeilen) für Partitionierung, LUKS, Btrfs |
| Image-Builder | `make_image.sh` | Erstellt bootfähige Images mit debootstrap und Btrfs-Snapshots |
| Konfiguration | `installer-files/boot/efi/installer.ini` | Voreinstellungen für die Installation |

### Backend-Endpunkte

| Endpunkt | Methode | Beschreibung |
|----------|---------|--------------|
| `/login` | POST | Systeminfo, EFI-Status, Hardware-Erkennung |
| `/block_devices` | GET | Liste verfügbarer Festplatten |
| `/install` | POST | Installation mit Formular-Parametern starten |
| `/process_status` | GET | Installationsfortschritt abfragen |
| `/process_output` | WS | WebSocket für Echtzeit-Log-Streaming |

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
ENABLE_POPCON=false              # Keine Telemetrie ohne Zustimmung

# Bildung
ENABLE_LEARNING_UNITS=true       # Lerneinheiten installieren
ENABLE_FLATHUB=true              # App-Store aktivieren

# Automatische Installation
AUTO_INSTALL=true                # Für unbeaufsichtigte Installation
```

## Testen

### Backend-Tests ausführen
```bash
cd backend
go test -v
```

Test-Fixtures liegen in `backend/test_data/`.

### VM-Testing mit Libvirt
```bash
# Heruntergeladenes Image erweitern (Images sind komprimiert)
truncate -s +500M mci-coaching-os*.img

# Hilfsskripte in internal-tools/virsh/
./internal-tools/virsh/build.sh   # Festplatte zum Bauen anhängen
./internal-tools/virsh/test.sh    # Festplatte zum Testen anhängen
```

VM benötigt UEFI-Firmware. Für TPM-Tests: `swtpm-tools` installieren.

## Technische Entscheidungen

| Technologie | Alternative | Begründung |
|-------------|-------------|------------|
| **Btrfs** | ext4, XFS | Subvolumes (@, @home, @swap), Timeshift-kompatibel, Snapshots |
| **systemd-boot** | GRUB | Einfacher, UEFI-nativ, schneller |
| **Dracut** | initramfs-tools | Bessere Btrfs/LUKS-Unterstützung |
| **KDE Plasma 6** | GNOME | Bildungsfreundlich, anpassbar, moderne Wayland-Integration |
| **Debian Testing** | Trixie/Stable | Aktuellere Pakete für Bildungssoftware |

### Einschränkungen
- **Nur AMD64 + UEFI** - kein Legacy-BIOS-Support
- **Nur KDE Plasma** - keine Desktop-Auswahl (Vereinfachung für Schulen)

## Verzeichnisstruktur

```
debian-installer-master/
├── backend/                    # Go-Backend
│   ├── main.go                 # Einstiegspunkt
│   ├── httpBackend.go          # HTTP-Server
│   ├── tui.go                  # Terminal-Oberfläche
│   ├── tuiModel.go             # Datenmodell
│   ├── tuiPassword.go          # Passwort-Komponente
│   └── test_data/              # Test-Fixtures
├── frontend/                   # Vue.js-Frontend
│   ├── src/
│   │   ├── App.vue             # Hauptkomponente
│   │   ├── components/
│   │   │   └── Password.vue    # Passwort-Eingabe
│   │   └── assets/             # CSS, Bilder
│   └── package.json
├── installer-files/            # Dateien für das Installer-Image
│   └── boot/efi/
│       └── installer.ini       # Konfiguration
├── installer.sh                # Haupt-Installationsscript
├── make_image.sh               # Image-Builder
└── CLAUDE.md                   # Diese Datei
```

## Für Entwickler

### Code-Kommentare
Alle Code-Kommentare sind auf Deutsch und für Schüler ab 14 Jahren verständlich geschrieben. Sie erklären nicht nur *was* der Code macht, sondern auch *warum*.

### Neue Felder hinzufügen
1. `backend/tuiModel.go` - Model-Struct erweitern
2. `backend/tui.go` - TUI-Formular erweitern
3. `frontend/src/App.vue` - Web-GUI erweitern
4. `installer-files/boot/efi/installer.ini` - Standardwert setzen
5. `installer.sh` - Variable verwenden

### DSGVO-Hinweise
- Keine personenbezogenen Daten ohne explizite Zustimmung
- ENABLE_POPCON standardmäßig deaktiviert
- Datenschutzerklärung im DSGVO-Dialog (App.vue)

## Lizenz

MCI Coaching OS - Copyright (C) 2025 Meik Cierpka
Original ODIN - Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
Siehe <https://www.gnu.org/licenses/> für Details.
