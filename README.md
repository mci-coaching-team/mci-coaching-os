# MCI Coaching OS

[![Build Status](https://github.com/mci-coaching-team/mci-coaching-os/actions/workflows/build.yml/badge.svg)](https://github.com/mci-coaching-team/mci-coaching-os/actions/workflows/build.yml)
[![Go Version](https://img.shields.io/badge/Go-1.25.6-00ADD8?logo=go)](https://go.dev/)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![Debian](https://img.shields.io/badge/Debian-Testing-A81D33?logo=debian)](https://www.debian.org/)
[![KDE Plasma](https://img.shields.io/badge/KDE-Plasma%206-1D99F3?logo=kde)](https://kde.org/)

Eine deutsche Bildungs-Distribution für Schulen und Bildungseinrichtungen.

![MCI Coaching OS](mci_coaching_logo.png)

## Überblick

MCI Coaching OS ist ein angepasstes Debian-Linux für den Bildungsbereich. Es basiert auf dem [Opinionated Debian Installer (ODIN)](https://github.com/r0b0/debian-installer) und wurde speziell für deutsche Schulen und Schüler ab 14 Jahren entwickelt.

### Hauptmerkmale

- **Debian Testing** (Rolling Release) für aktuellstes KDE Plasma 6
- **Vollständig deutsche Oberfläche** - UI, Dokumentation und Code-Kommentare
- **Vorinstallierte Lerneinheiten** - Python, Webentwicklung, Datenbanken, Netzwerke
- **DSGVO-konform** - Festplattenverschlüsselung (LUKS) mit TPM-Unterstützung
- **Modern und sicher** - Btrfs-Dateisystem mit Snapshots, automatische Sicherheitsupdates

### Für Schüler

```
┌─────────────────────────────────────────────────────────────────┐
│                    WAS IST MCI COACHING OS?                      │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Ein Linux-Betriebssystem speziell für den Informatik-          │
│  Unterricht. Du lernst:                                          │
│                                                                  │
│  • Linux-Grundlagen und Terminal-Befehle                        │
│  • Programmieren mit Python                                      │
│  • Webentwicklung (HTML, CSS, JavaScript)                       │
│  • Datenbanken mit SQL                                          │
│  • Netzwerk-Grundlagen                                          │
│                                                                  │
│  Alles mit deutschen Anleitungen und Beispielen!                │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Installation

### Voraussetzungen

- 64-Bit Computer mit UEFI
- Mindestens 20 GB freier Speicherplatz
- USB-Stick (mindestens 8 GB)
- Internetverbindung (empfohlen)

### Schritt-für-Schritt Anleitung

1. **Image herunterladen** (siehe [Releases](../../releases))

2. **USB-Stick erstellen**
   ```bash
   # Linux/macOS:
   sudo dd if=mci-coaching-os.img of=/dev/sdX bs=4M status=progress

   # Windows: Verwende Etcher oder Win32DiskImager
   ```

3. **Vom USB-Stick booten**
   - Computer neustarten
   - Boot-Menü öffnen (meist F12, F2 oder ESC)
   - USB-Stick auswählen

4. **Installation starten**
   - Installer-Icon auf dem Desktop klicken
   - Formular im Browser ausfüllen
   - "Installieren" klicken

5. **Fertig!**
   - Computer neustarten
   - USB-Stick entfernen
   - MCI Coaching OS genießen!

## Lerneinheiten

Nach der Installation findest du die Lerneinheiten unter:
```
/usr/share/mci-coaching-os/lerneinheiten/
```

Oder klicke auf das Desktop-Symbol "MCI Lerneinheiten".

### Verfügbare Module

| Modul | Inhalt | Schwierigkeit |
|-------|--------|---------------|
| 01 - Linux-Grundlagen | Dateisystem, Benutzer, Rechte | Anfänger |
| 02 - Terminal-Basics | Befehle, Navigation, Pipes | Anfänger |
| 03 - Python-Einführung | Variablen, Schleifen, Funktionen | Anfänger |
| 04 - Webentwicklung | HTML, CSS, JavaScript | Mittel |
| 05 - Datenbanken | SQL, SQLite | Mittel |
| 06 - Netzwerke | TCP/IP, DNS, HTTP | Fortgeschritten |
| 07 - Künstliche Intelligenz | Lokale KI mit Ollama, API-Zugriff | Mittel |

## Technische Details

### System-Konfiguration

- **Basis:** Debian Testing (Rolling Release)
- **Desktop:** KDE Plasma 6 (Wayland)
- **Dateisystem:** Btrfs mit Subvolumes (@, @home, @swap)
- **Bootloader:** systemd-boot mit UKI
- **Verschlüsselung:** LUKS2 mit TPM-Unterstützung

### Vorinstallierte Software

**Flatpak-Anwendungen** (beim ersten Boot installiert):
- Firefox - Webbrowser
- LibreOffice - Office-Suite (deutsch)
- GIMP, Inkscape - Grafik & Design
- Geany - Code-Editor
- DB Browser for SQLite - Datenbank-GUI
- Kalzium - Periodensystem
- Okular - PDF-Viewer (optional)
- Alpaca + Ollama - Lokale KI-Werkzeuge (optional)

**System-Pakete** (via apt):
- Python 3 + IDLE + pip
- SQLite (Kommandozeile)
- htop, tree, curl, nano, git

### Partitionierung

```
┌─────────────────────────────────────────────────────────────────┐
│                         FESTPLATTE                               │
├──────────────┬──────────────────────────────────────────────────┤
│  EFI (1 GB)  │              Root-Partition (Rest)               │
│    FAT32     │                    LUKS2                         │
│              │  ┌────────────────────────────────────────────┐  │
│              │  │              Btrfs-Dateisystem             │  │
│              │  ├──────────┬──────────┬──────────────────────┤  │
│              │  │    @     │  @home   │        @swap         │  │
│              │  │  System  │ Benutzer │    Auslagerung       │  │
│              │  └──────────┴──────────┴──────────────────────┘  │
└──────────────┴──────────────────────────────────────────────────┘
```

## Sicherheit

### DSGVO-Konformität

- **Festplattenverschlüsselung:** Alle Daten werden mit LUKS2 verschlüsselt
- **Keine Telemetrie:** Keine Daten werden an externe Server gesendet
- **Automatische Updates:** Sicherheitsupdates werden automatisch installiert
- **Firewall:** UFW ist standardmäßig aktiviert

### SecureBoot

MCI Coaching OS unterstützt zwei SecureBoot-Modi:

1. **Einfacher Modus:** Verwendet von Microsoft/Debian signierte Komponenten
2. **Vollständiger Modus (MOK):** Eigene Machine Owner Keys für maximale Sicherheit

<details>
<summary>Screenshots der MOK-Registrierung</summary>

![MOK Schritt 1](readme-files/Screenshot_mok_import_01.png)
![MOK Schritt 2](readme-files/Screenshot_mok_import_02.png)
![MOK Schritt 3](readme-files/Screenshot_mok_import_03.png)
![MOK Schritt 4](readme-files/Screenshot_mok_import_04.png)
![MOK Schritt 5](readme-files/Screenshot_mok_import_05.png)
![MOK Schritt 6](readme-files/Screenshot_mok_import_06.png)

</details>

## Entwicklung

### Projekt-Struktur

```
mci-coaching-os/
├── backend/                 # Go-Backend (API-Server)
├── frontend/                # Vue.js-Frontend (Web-UI)
├── scripts/
│   ├── installer/           # Modulare Installer-Skripte
│   └── image-builder/       # Image-Erstellungs-Skripte
├── installer-files/         # Dateien für das Installer-Image
│   └── usr/share/mci-coaching-os/
│       └── lerneinheiten/   # Bildungsmaterialien
├── installer.sh             # Haupt-Installationsskript
└── make_image.sh            # Image-Builder-Skript
```

### Eigenes Image erstellen

```bash
# 1. Repository klonen
git clone https://github.com/mci-coaching-team/mci-coaching-os.git
cd mci-coaching-os

# 2. Variablen anpassen (DISK, etc.)
nano make_image.sh

# 3. Image erstellen (als root)
sudo ./make_image.sh
```

### Container-Entwicklung

```bash
# Backend und Frontend Container bauen
podman-compose build

# Container starten
podman-compose up -d

# Testen
curl http://localhost:5050/login  # Backend
curl http://localhost:8180/       # Frontend
```

### Tests ausführen

```bash
# Go-Backend Tests
cd backend && go test -v ./...

# ShellCheck für alle Skripte
./scripts/shellcheck-all.sh
```

## FAQ

**Welche Hardware wird unterstützt?**
- 64-Bit Computer mit UEFI (kein Legacy-BIOS)
- Die meiste moderne Hardware wird unterstützt
- NVIDIA-Treiber können während der Installation ausgewählt werden

**Kann ich Windows daneben behalten?**
- Nein, MCI Coaching OS überschreibt die gesamte Festplatte
- Für Dual-Boot verwende eine separate Festplatte oder virtuelle Maschine

**Wie ändere ich das Tastaturlayout?**
```bash
sudo dpkg-reconfigure keyboard-configuration
sudo setupcon
```

**TPM-Entsperrung funktioniert nicht mehr?**
```bash
sudo systemd-cryptenroll --tpm2-pcrs=secure-boot-policy+shim-policy \
    --tpm2-device=auto --tpm2-pcrlock= --wipe-slot=tpm2 /dev/vda2
```

**Wie nutze ich die lokale KI (Ollama)?**
1. Starte "Alpaca" aus dem Anwendungsmenü
2. Lade ein Modell herunter (z.B. `llama3.2` oder `gemma2:2b`)
3. Beginne zu chatten!

Für API-Zugriff (n8n, eigene Skripte): `http://localhost:11434`

**Welche KI-Modelle werden empfohlen?**
- `llama3.2` - Gute Balance (2 GB, empfohlen)
- `gemma2:2b` - Klein und schnell (1.5 GB)
- `mistral` - Hohe Textqualität (4 GB)
- `codellama` - Für Programmierung (4 GB)

## Mitwirken

Wir freuen uns über Beiträge!

- **Issues melden:** [GitHub Issues](../../issues)
- **Code beitragen:** Fork erstellen, Änderungen machen, Pull Request öffnen
- **Dokumentation verbessern:** Besonders Lerneinheiten sind willkommen

## Lizenz

Dieses Projekt steht unter der **GNU General Public License v3** (GPLv3).

Basierend auf dem [Opinionated Debian Installer](https://github.com/r0b0/debian-installer) von Robert T.

## Credits

- **Meik Cierpka** - MCI Coaching OS Anpassungen
- **Robert T.** - Original ODIN Projekt
- **Debian-Projekt** - Basis-Betriebssystem
- **KDE-Projekt** - Plasma Desktop

---

**MCI Coaching OS** - Linux lernen leicht gemacht!
