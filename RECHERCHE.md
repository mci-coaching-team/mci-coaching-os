# MCI Coaching OS - Recherche-Dokumentation

**Stand:** 23. Januar 2026
**Autor:** Meik Cierpka / Claude Code

Diese Datei dokumentiert alle Recherchen und Entscheidungen für das Projekt.

---

## 1. Debian-Versionen (Stand: Januar 2026)

### Quellen
- [Debian Releases](https://www.debian.org/releases/)
- [Debian Trixie Release Information](https://www.debian.org/releases/trixie/)
- [Debian 13.3 Release News](https://www.debian.org/News/2026/20260110)

### Aktuelle Versionen

| Codename | Status | Version | Release-Datum |
|----------|--------|---------|---------------|
| Trixie | **Stable** | 13.3 | 10.01.2026 |
| Forky | Testing | 14 | - |
| Sid | Unstable | - | Rolling |

### Wichtige Änderung
**Debian 13 "Trixie" wurde am 9. August 2025 als Stable veröffentlicht!**

Das bedeutet für MCI Coaching OS:
- Wir sollten **Trixie (Stable)** verwenden für Stabilität
- Oder **Forky (Testing)** für neueste Pakete
- Backports sind jetzt für Trixie verfügbar

### Entscheidung
**Wir verwenden Debian "Testing" als Rolling Release.**

Begründung:
1. Immer aktuelle Pakete (KDE Plasma, Kernel, etc.)
2. Rolling Release - keine großen Upgrades nötig
3. "Testing" rollt automatisch zu neuen Versionen (Forky → nächste)
4. Ideal für Bildungsumgebungen die aktuelle Software brauchen

### Optimale sources.list für Testing
Quelle: https://gist.github.com/hakerdefo/1599cb664cc3c2f125a45248d9c6c71d

```
deb https://ftp.debian.org/debian/ testing contrib main non-free non-free-firmware
deb https://ftp.debian.org/debian/ testing-updates contrib main non-free non-free-firmware
deb https://ftp.debian.org/debian/ testing-proposed-updates contrib main non-free non-free-firmware
deb https://ftp.debian.org/debian/ testing-backports contrib main non-free non-free-firmware
deb https://security.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
```

---

## 2. KDE Plasma 6 (Stand: Januar 2026)

### Quellen
- [KDE Plasma 6 - Debian Wiki](https://wiki.debian.org/Plasma%206)
- [KDE Plasma 6.6 Beta Release](https://planet.kde.org/kde-community-2026-01-13-kde-plasma-6-6-beta-release/)
- [plasma-desktop - Debian Package Tracker](https://tracker.debian.org/pkg/plasma-desktop)

### Versionen in Debian

| Repository | KDE Plasma | KDE Frameworks |
|------------|------------|----------------|
| Trixie (Stable) | 6.3 | 6.x |
| Forky (Testing) | 6.5.4 | 6.13 |
| Unstable | 6.5.4+ | 6.13 |

### KDE Plasma 6.6 Beta
- Veröffentlicht: 13. Januar 2026
- Neue Module: plasma-login-manager, plasma-keyboard, plasma-setup
- Wird voraussichtlich in Forky landen

### Installation in Debian
```bash
# Metapaket für vollständige KDE-Installation
apt install task-kde-desktop

# Wayland-Unterstützung (Standard seit Debian 12)
apt install plasma-workspace-wayland

# Deutsche Sprachpakete
apt install kde-l10n-de
```

---

## 3. systemd-repart (Stand: Januar 2026)

### Quellen
- [systemd-repart(8) - Debian Manpages](https://manpages.debian.org/testing/systemd/systemd-repart.8.en.html)
- [repart.d(5) - Debian Manpages](https://manpages.debian.org/testing/systemd/repart.d.5.en.html)
- [systemd - Debian Package Tracker](https://tracker.debian.org/pkg/systemd)

### Aktuelle Version
- systemd 258.1-1 in Testing (Oktober 2025)
- Dokumentation zuletzt aktualisiert: 12.03.2025

### Wichtige Konfigurationsoptionen

```ini
[Partition]
Type=esp|root|home|swap
UUID=...
SizeMinBytes=...
SizeMaxBytes=...
Format=vfat|btrfs|ext4|swap
Encrypt=off|key-file|tpm2|key-file+tpm2
MakeDirectories=/@ /@home
Subvolumes=/@ /@home
```

### Bekannte Probleme
- **Sector-Size Bug**: https://github.com/systemd/systemd/issues/37801
  - Workaround: `--sector-size=512`
  - Behoben in systemd 258

### LUKS-Verschlüsselung
- LUKS2-UUID wird automatisch von Partition-UUID abgeleitet
- TPM2-Enrollment: `--tpm2-device=auto --tpm2-pcrs=`

---

## 4. Bash-Scripting Best Practices (2025/2026)

### Quellen
- [Best Practices for Bash Scripting 2025 - Medium](https://medium.com/@prasanna.a1.usage/best-practices-we-need-to-follow-in-bash-scripting-in-2025-cebcdf254768)
- [Debian Policy - Maintainer Scripts](https://www.debian.org/doc/debian-policy/ch-maintainerscripts.html)
- [Debian Developer's Reference - Best Packaging Practices](https://www.debian.org/doc/developers-reference/best-pkging-practices.html)

### Empfehlungen

1. **Strict Mode verwenden**
   ```bash
   set -euo pipefail
   ```

2. **Modularität**
   - Google Style Guide: Skripte unter 50 Zeilen halten
   - Unser Kompromiss: Max. 250 Zeilen pro Modul
   - Funktionen in separate Dateien auslagern

3. **Shellcheck verwenden**
   ```bash
   shellcheck script.sh
   ```

4. **POSIX-Kompatibilität**
   - Debian empfiehlt POSIX-Shell für Maintainer-Skripte
   - Bash-spezifische Features mit `#!/bin/bash` Shebang

5. **Dokumentation**
   - Ausführliche Kommentare für Schüler
   - Header mit Copyright und Beschreibung
   - Erklärung von komplexen Befehlen

---

## 5. Projektstruktur-Entscheidungen

### Modulare Skript-Struktur

```
scripts/
├── installer/
│   ├── installer.sh              # Orchestrierung (< 100 Zeilen)
│   └── modules/
│       ├── 00_config.sh          # Konfiguration
│       ├── 01_validation.sh      # Eingabeprüfung
│       ├── 02_partition.sh       # Partitionierung
│       ├── 03_encryption.sh      # LUKS-Setup
│       ├── 04_filesystem.sh      # Btrfs-Subvolumes
│       ├── 05_bootstrap.sh       # Debootstrap
│       ├── 06_packages.sh        # Paketinstallation
│       ├── 07_users.sh           # Benutzereinrichtung
│       ├── 08_bootloader.sh      # systemd-boot
│       ├── 09_security.sh        # Firewall, Updates
│       ├── 10_education.sh       # Lernpakete
│       └── 11_cleanup.sh         # Aufräumen
│
├── image-builder/
│   ├── make_image.sh             # Orchestrierung
│   └── modules/
│       ├── 00_config.sh
│       ├── 01_requirements.sh
│       ├── 02_partition.sh
│       ├── 03_bootstrap.sh
│       ├── 04_packages.sh
│       ├── 05_desktop.sh
│       ├── 06_installer.sh
│       └── 07_finalize.sh
│
└── lib/
    ├── colors.sh                 # Farbausgabe
    ├── logging.sh                # Logging-Funktionen
    └── utils.sh                  # Hilfsfunktionen
```

### Vorteile dieser Struktur
1. **Wartbarkeit**: Jedes Modul < 250 Zeilen
2. **Testbarkeit**: Module einzeln testbar
3. **Lesbarkeit**: Klare Trennung der Zuständigkeiten
4. **Lerneffekt**: Schüler verstehen einzelne Schritte

---

## 6. Sicherheitsempfehlungen

### DSGVO-Konformität
- ENABLE_POPCON=false (keine Telemetrie ohne Zustimmung)
- Lokale Datenverarbeitung
- Datenschutzerklärung im Installer

### System-Härtung
1. **UFW Firewall**
   ```bash
   ufw default deny incoming
   ufw default allow outgoing
   ufw enable
   ```

2. **Automatische Updates**
   ```bash
   apt install unattended-upgrades
   dpkg-reconfigure -plow unattended-upgrades
   ```

3. **Passwort-Richtlinien**
   - Mindestens 8 Zeichen
   - Groß-/Kleinbuchstaben + Zahlen empfohlen

---

## 7. Rolling Release Strategie

### Warum Testing als Rolling Release?

1. **Automatische Updates**: System bleibt immer aktuell
2. **Keine Major-Upgrades**: Kein Wechsel von Trixie zu Forky nötig
3. **Aktuelle Software**: KDE Plasma, Kernel, etc. immer auf neuestem Stand
4. **Bildungsgeeignet**: Schüler arbeiten mit aktueller Technologie

### sources.list Konfiguration

Die optimale Konfiguration für Debian Testing Rolling Release:
- Quelle: https://gist.github.com/hakerdefo/1599cb664cc3c2f125a45248d9c6c71d
- HTTPS statt HTTP für Sicherheit
- Alle 5 Repositories für vollständige Abdeckung

---

## 8. Offene Fragen / TODO

- [ ] Logo-Datei vom Benutzer erhalten
- [ ] TPM2-Enrollment mit SecureBoot testen
- [ ] KDE Plasma 6.6 evaluieren wenn stable
- [ ] Automatische Update-Strategie für Rolling Release definieren

---

## Änderungshistorie

| Datum | Änderung |
|-------|----------|
| 23.01.2026 | Initiale Recherche-Dokumentation |
| 23.01.2026 | Debian Trixie ist jetzt Stable (nicht mehr Testing!) |
| 23.01.2026 | Entscheidung: Verwende Trixie (Stable) statt Testing |
