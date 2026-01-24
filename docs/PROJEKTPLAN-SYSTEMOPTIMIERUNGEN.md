# MCI Coaching OS - Projektplan: Systemoptimierungen

## Projektübersicht

Dieses Dokument beschreibt die schrittweise Integration der optimierten Systemeinstellungen
vom Golden-Master-System in das MCI Coaching OS Installer-Projekt.

**Datum:** 24.01.2026
**Version:** 2.0
**Status:** ABGESCHLOSSEN

---

## 1. Ist-Analyse

### 1.1 Golden-Master System (Host)

Das analysierte System enthält umfangreiche Optimierungen:

| Kategorie | Komponenten | Status auf Host |
|-----------|-------------|-----------------|
| **ZRAM** | zstd-Kompression, 50% RAM, Priority 32767 | ✅ Aktiv |
| **Sysctl** | Performance, Security, Network (BBR) | ✅ Konfiguriert |
| **MCI-Tools** | 35+ Verwaltungsskripte | ⚠️ Teilweise funktionsfähig |
| **Systemd Services** | ZRAM, Health-Monitor, Backup-Timer | ⚠️ Teilweise aktiv |
| **I/O-Scheduler** | Automatische Erkennung (NVMe/SSD/HDD) | ✅ Funktioniert |
| **Kernel-Härtung** | ASLR, ptrace, BPF, DSGVO-konform | ✅ Aktiv |

### 1.2 Referenz-Ordner (MCI-COACHING-OS/VORLAGEN)

Der Ordner enthält **1.497 Dateien** in 13 Modulen:

```
VORLAGEN/MCI_Coaching_OS/
├── 00_Projekt_Info/      # Dokumentation, Compliance
├── 01_Grundinstallation/ # Basis-Setup-Skripte
├── 02_Sicherheit/        # Firewall, AppArmor, Audit
├── 03_Netzwerk/          # DNS-over-TLS, VPN
├── 04_Desktop/           # KDE-Anpassungen, Widgets
├── 05_KI_Stack/          # Ollama, Alpaca
├── 06_Container/         # Podman, N8N
├── 07_Automatisierung/   # N8N Workflows
├── 08_Branding/          # Themes, Icons, Plymouth
├── 09_ISO_Erstellung/    # Penguins-Eggs, Calamares
├── 10_Werkzeuge/         # MCI-Tools (mci-*)
├── 11_Tests/             # Smoke, Integration, Regression
├── 12_Konfiguration/     # Systemd, Sysctl, Ansible
└── 13_Drittanbieter/     # Firefox-Theme, GRUB-Themes
```

### 1.3 Aktueller Installer (debian-installer-master)

Bereits implementiert:
- ✅ Modularer Installer (14 Module)
- ✅ LUKS-Verschlüsselung mit TPM
- ✅ Btrfs mit Subvolumes
- ✅ KDE Plasma 6 (Wayland)
- ✅ Flatpak-Integration (First-Boot)
- ✅ KI-Integration (Alpaca + Ollama)
- ✅ Plymouth + WhiteSur Branding

Implementiert (Sprint 1-4):
- ✅ ZRAM-Konfiguration (Sprint 1)
- ✅ Sysctl-Optimierungen (Performance/Security) (Sprint 1)
- ✅ MCI-Tools (mci-about, mci-health-check, etc.) (Sprint 2)
- ✅ I/O-Scheduler-Optimierung (Sprint 1)
- ✅ AppArmor-Profile (Sprint 3)
- ✅ Systemd User-Services (Backup-Timer, Wallpaper-Timer) (Sprint 3)
- ✅ Dokumentation & Tests (Sprint 4)

---

## 2. Bekannte Probleme auf dem Golden-Master

Die folgenden Komponenten funktionieren noch nicht korrekt:

| Problem | Beschreibung | Priorität |
|---------|--------------|-----------|
| **mci-launcher** | Startet nicht korrekt / Desktop-Integration fehlt | 🔴 Hoch |
| **mci-zram.service** | Inaktiv (ZRAM läuft über anderen Mechanismus) | 🟡 Mittel |
| **Wallpaper-Timer** | User-Service nicht aktiviert | 🟡 Mittel |
| **mci-health-monitor** | Service-Abhängigkeiten unklar | 🟡 Mittel |
| **AppArmor-Profile** | Nicht alle Profile getestet | 🟡 Mittel |
| **N8N-Integration** | Container-Netzwerk-Probleme möglich | 🟡 Mittel |

---

## 3. Implementierungsplan

### Phase 1: Performance-Grundlagen (Priorität: HOCH)

#### 3.1.1 ZRAM-Integration

**Ziel:** RAM-basiertes Swap mit zstd-Kompression

**Dateien zu erstellen:**

```
scripts/installer/modules/15_performance.sh     # Neues Modul
installer-files/etc/systemd/system/mci-zram.service
installer-files/etc/default/zram-config
installer-files/usr/local/bin/mci-zram-setup
```

**Konfiguration:**
```bash
ZRAM_ALGORITHM=zstd        # Beste Kompression für Desktop
ZRAM_PERCENTAGE=50         # 50% des physischen RAM
ZRAM_PRIORITY=32767        # Höchste Priorität (vor Disk-Swap)
ZRAM_SWAPPINESS=180        # Optimal für ZRAM (nicht für HDD!)
```

**Abhängigkeiten:**
- Kernel-Modul: `zram`
- Paket: `zstd` (für Kompression)

**Testkriterien:**
- [ ] ZRAM erscheint in `/proc/swaps`
- [ ] Priorität = 32767
- [ ] Kompression aktiv (zramctl zeigt ratio)

---

#### 3.1.2 Sysctl Performance-Optimierungen

**Ziel:** Kernel-Parameter für bessere Desktop-Performance

**Dateien zu erstellen:**

```
installer-files/etc/sysctl.d/99-mci-performance.conf
```

**Wichtige Parameter:**
```bash
# Memory (ZRAM-optimiert)
vm.swappiness = 180
vm.vfs_cache_pressure = 50
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5
vm.page-cluster = 0

# Netzwerk (BBR)
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.ipv4.tcp_fastopen = 3

# Scheduler
kernel.sched_autogroup_enabled = 1
```

**Testkriterien:**
- [ ] `sysctl vm.swappiness` zeigt 180
- [ ] `sysctl net.ipv4.tcp_congestion_control` zeigt bbr
- [ ] Keine Kernel-Warnungen in dmesg

---

#### 3.1.3 Sysctl Security-Optimierungen (DSGVO)

**Ziel:** Kernel-Härtung für Datenschutz

**Dateien zu erstellen:**

```
installer-files/etc/sysctl.d/99-mci-security.conf
```

**Wichtige Parameter:**
```bash
# Kernel-Härtung
kernel.randomize_va_space = 2       # ASLR Maximum
kernel.kptr_restrict = 2            # Kernel-Pointer verstecken
kernel.dmesg_restrict = 1           # dmesg nur für root
kernel.yama.ptrace_scope = 2        # ptrace einschränken
kernel.unprivileged_bpf_disabled = 1

# Dateisystem-Schutz
fs.protected_hardlinks = 1
fs.protected_symlinks = 1
fs.protected_fifos = 2
fs.protected_regular = 2

# Netzwerk-Sicherheit
net.ipv4.conf.all.rp_filter = 1
net.ipv4.tcp_syncookies = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
```

**Testkriterien:**
- [ ] `cat /proc/sys/kernel/randomize_va_space` zeigt 2
- [ ] Normale Anwendungen funktionieren noch
- [ ] Lynis-Audit zeigt verbesserten Score

---

#### 3.1.4 I/O-Scheduler-Optimierung

**Ziel:** Automatische Erkennung des optimalen I/O-Schedulers

**Dateien zu erstellen:**

```
installer-files/etc/udev/rules.d/60-mci-io-scheduler.rules
installer-files/usr/local/bin/mci-io-scheduler
```

**Logik:**
```
NVMe  → none (bereits optimiert im Controller)
SSD   → mq-deadline (niedrige Latenz)
HDD   → bfq (faire Bandbreitenverteilung)
```

**Testkriterien:**
- [ ] `cat /sys/block/nvme0n1/queue/scheduler` zeigt `[none]`
- [ ] `cat /sys/block/sda/queue/scheduler` zeigt `[mq-deadline]` oder `[bfq]`

---

### Phase 2: MCI-Tools Integration (Priorität: HOCH)

#### 3.2.1 Kern-Tools (Essentiell)

| Tool | Funktion | Komplexität |
|------|----------|-------------|
| `mci-launcher` | Zentrales Startmenü / Dashboard | 🔴 Hoch |
| `mci-health-check` | System-Diagnose | 🟡 Mittel |
| `mci-update` | Intelligentes Update (APT+Flatpak) | 🟡 Mittel |
| `mci-cleanup` | System-Bereinigung | 🟢 Niedrig |
| `mci-about` | Systeminformationen | 🟢 Niedrig |

**Dateien zu erstellen:**

```
installer-files/usr/local/bin/mci-launcher
installer-files/usr/local/bin/mci-health-check
installer-files/usr/local/bin/mci-update
installer-files/usr/local/bin/mci-cleanup
installer-files/usr/local/bin/mci-about
installer-files/usr/share/applications/mci-launcher.desktop
installer-files/usr/share/applications/mci-health-check.desktop
```

**Abhängigkeiten für mci-launcher:**
- `kdialog` oder `zenity` für GUI-Dialoge
- `yad` für erweiterte Dialoge (optional)
- Evtl. Python + PyQt6 für komplexeres UI

---

#### 3.2.2 Backup-Tools

| Tool | Funktion |
|------|----------|
| `mci-backup` | Verschlüsseltes Backup erstellen |
| `mci-restore` | Backup wiederherstellen |

**Backup-Strategie:**
- Backend: `restic` oder `borg` (verschlüsselt)
- Ziele: Lokal, USB, NAS, Cloud (optional)
- Timer: Täglich/Wöchentlich via systemd

---

#### 3.2.3 KI-Tools

| Tool | Funktion |
|------|----------|
| `mci-ollama-status` | Ollama-Server Status |
| `mci-ai-chat` | Terminal-basierter KI-Chat |
| `mci-ollama-gpu-setup` | GPU-Erkennung und Treiber |

---

#### 3.2.4 Performance-Tools

| Tool | Funktion |
|------|----------|
| `mci-benchmark` | System-Benchmark |
| `mci-performance` | KDE Performance-Profile |
| `mci-perf-tuner` | CachyOS-Style Tuner |
| `mci-process-priority` | Ananicy-ähnliche Priorisierung |

---

### Phase 3: Systemd-Integration (Priorität: MITTEL)

#### 3.3.1 System-Services

| Service | Funktion | Typ |
|---------|----------|-----|
| `mci-zram.service` | ZRAM-Swap initialisieren | oneshot |
| `mci-firstboot.service` | Erste-Boot-Konfiguration | oneshot |
| `mci-health-monitor.service` | Kontinuierliche Überwachung | simple |
| `mci-security-audit.timer` | Regelmäßige Sicherheits-Audits | timer |

#### 3.3.2 User-Services (pro Benutzer)

| Service | Funktion | Typ |
|---------|----------|-----|
| `mci-backup.timer` | Automatische Backups | timer |
| `mci-wallpaper-day.timer` | Tages-Hintergrund (06:00) | timer |
| `mci-wallpaper-night.timer` | Nacht-Hintergrund (20:00) | timer |

**Pfade:**
```
installer-files/etc/systemd/system/           # System-Services
installer-files/etc/systemd/user/             # User-Services (Skeleton)
```

---

### Phase 4: Sicherheit (Priorität: MITTEL)

#### 3.4.1 AppArmor-Profile

Zu integrierende Profile:

| Anwendung | Profil | Risiko |
|-----------|--------|--------|
| Firefox | `mci-firefox` | Hoch (Browser) |
| Chromium | `mci-chromium` | Hoch (Browser) |
| LibreOffice | `mci-libreoffice` | Mittel |
| Thunderbird | `mci-thunderbird` | Mittel (Email) |
| VLC | `mci-vlc` | Niedrig |
| Ollama | `mci-ollama` | Mittel (Netzwerk) |

**Pfade:**
```
installer-files/etc/apparmor.d/mci-firefox
installer-files/etc/apparmor.d/mci-chromium
...
```

#### 3.4.2 Modprobe-Blacklists

Unsichere/ungenutzte Module deaktivieren:

```
installer-files/etc/modprobe.d/mci-fs-blacklist.conf
```

```bash
# Ungenutzte Dateisysteme (Angriffsfläche reduzieren)
blacklist ufs
blacklist qnx4
blacklist hfsplus
blacklist hfs
blacklist minix
blacklist jfs
```

---

### Phase 5: Desktop-Integration (Priorität: MITTEL)

#### 3.5.1 Autostart

```
installer-files/etc/xdg/autostart/mci-launcher.desktop
installer-files/etc/skel/.config/autostart/mci-welcome.desktop
```

#### 3.5.2 Desktop-Einträge

```
installer-files/usr/share/applications/mci-*.desktop
```

#### 3.5.3 Kontextmenü-Aktionen (Dolphin)

```
installer-files/usr/share/kio/servicemenus/mci-*.desktop
```

---

### Phase 6: Dokumentation & Tests (Priorität: NIEDRIG)

#### 3.6.1 Integrierte Dokumentation

```
installer-files/usr/share/doc/mci-coaching-os/
├── BENUTZERHANDBUCH.md
├── ADMIN-HANDBUCH.md
└── QUICKSTART.md
```

#### 3.6.2 Test-Suite

```
scripts/tests/
├── smoke-tests.sh        # Schnelle Basis-Tests
├── integration-tests.sh  # Umfassende Tests
└── regression-tests.sh   # Stabilitäts-Tests
```

---

## 4. Implementierungs-Reihenfolge

### Sprint 1: Performance-Grundlagen (Woche 1-2)

```mermaid
graph LR
    A[15_performance.sh] --> B[ZRAM-Setup]
    A --> C[Sysctl Performance]
    A --> D[Sysctl Security]
    A --> E[I/O-Scheduler]
    B --> F[Test: /proc/swaps]
    C --> G[Test: sysctl -a]
    E --> H[Test: udev rules]
```

**Schritte:**

1. **Modul erstellen:** `scripts/installer/modules/15_performance.sh`
2. **ZRAM-Dateien kopieren** aus MCI-COACHING-OS
3. **Sysctl-Configs anpassen** und testen
4. **I/O-Scheduler udev-Regeln** implementieren
5. **Integration in installer.sh** (INSTALL_STEPS erweitern)
6. **Tests ausführen**

---

### Sprint 2: MCI-Tools Kern (Woche 3-4)

```mermaid
graph LR
    A[mci-about] --> B[mci-health-check]
    B --> C[mci-update]
    C --> D[mci-cleanup]
    D --> E[mci-launcher]
    E --> F[Desktop-Integration]
```

**Schritte:**

1. **Einfache Tools zuerst:** `mci-about`, `mci-cleanup`
2. **Komplexere Tools:** `mci-health-check`, `mci-update`
3. **mci-launcher debuggen** und integrieren
4. **Desktop-Einträge erstellen**
5. **Autostart konfigurieren**

---

### Sprint 3: Systemd & Sicherheit (Woche 5-6)

**Schritte:**

1. **Systemd-Services erstellen**
2. **User-Services (Backup, Wallpaper)**
3. **AppArmor-Profile integrieren**
4. **Modprobe-Blacklists**
5. **Tests ausführen**

---

### Sprint 4: Dokumentation & Feinschliff (Woche 7-8)

**Schritte:**

1. **Dokumentation aktualisieren**
2. **Test-Suite vervollständigen**
3. **CI/CD-Pipeline erweitern**
4. **Release-Vorbereitung**

---

## 5. Dateien-Mapping

### Quell- und Ziel-Pfade

| Quelle (MCI-COACHING-OS) | Ziel (debian-installer-master) |
|--------------------------|--------------------------------|
| `12_Konfiguration/Performance/ZRAM/` | `installer-files/etc/default/` + `usr/local/bin/` |
| `12_Konfiguration/Systemd/sysctl.d/` | `installer-files/etc/sysctl.d/` |
| `12_Konfiguration/Performance/IO/` | `installer-files/etc/udev/rules.d/` |
| `10_Werkzeuge/*.sh` | `installer-files/usr/local/bin/mci-*` |
| `12_Konfiguration/Systemd/system/` | `installer-files/etc/systemd/system/` |
| `12_Konfiguration/Systemd/user/` | `installer-files/etc/systemd/user/` |
| `02_Sicherheit/AppArmor_Profile/` | `installer-files/etc/apparmor.d/` |
| `04_Desktop/Anwendungen/` | `installer-files/usr/share/applications/` |
| `docs/` | `installer-files/usr/share/doc/mci-coaching-os/` |

---

## 6. Abhängigkeiten

### Neue Pakete (via 06_packages.sh)

```bash
# Performance
zstd                    # ZRAM-Kompression
preload                 # Adaptive Preloading (optional)
ananicy-cpp             # Process Priority (optional, AUR)

# Backup
restic                  # Verschlüsseltes Backup
borgbackup              # Alternative zu restic

# Monitoring
htop                    # Interaktiver Process-Viewer
btop                    # Moderner System-Monitor
duf                     # Disk Usage (modern)

# Security
lynis                   # Security Auditing
apparmor-utils          # AppArmor Management
auditd                  # DSGVO-Logging

# GUI-Dialoge für MCI-Tools
kdialog                 # KDE Dialoge
yad                     # Yet Another Dialog (erweitert)
```

---

## 7. Risiken und Mitigationen

| Risiko | Wahrscheinlichkeit | Impact | Mitigation |
|--------|-------------------|--------|------------|
| ZRAM-Kompression instabil | Niedrig | Hoch | Fallback auf lz4, Tests |
| Sysctl bricht Anwendungen | Mittel | Mittel | Konservative Defaults, Tests |
| mci-launcher startet nicht | Hoch | Mittel | Schrittweises Debugging |
| AppArmor blockiert zu viel | Mittel | Mittel | Complain-Mode zuerst |
| Systemd-Services Konflikte | Mittel | Niedrig | Abhängigkeiten prüfen |

---

## 8. Testplan

### 8.1 Unit-Tests (pro Komponente)

```bash
# ZRAM-Test
test_zram_active() {
    grep -q "zram0" /proc/swaps
}

# Sysctl-Test
test_sysctl_performance() {
    [ "$(sysctl -n vm.swappiness)" -eq 180 ]
}

# MCI-Tool-Test
test_mci_about() {
    mci-about --version
}
```

### 8.2 Integrations-Tests

```bash
# Vollständiger Boot-Test
test_full_boot() {
    # 1. ZRAM aktiv
    # 2. Sysctl geladen
    # 3. Services running
    # 4. Desktop startet
    # 5. mci-launcher verfügbar
}
```

### 8.3 Performance-Benchmarks

```bash
# Vor/Nach Vergleich
- Boot-Zeit
- RAM-Nutzung
- Swap-Nutzung unter Last
- Anwendungs-Startzeiten
```

---

## 9. Abgeschlossene Meilensteine

### Sprint 1: Performance-Grundlagen ✅
- [x] Modul 15_performance.sh erstellt
- [x] ZRAM-Integration implementiert
- [x] Sysctl-Configs integriert (Performance + Security)
- [x] I/O-Scheduler implementiert

### Sprint 2: MCI-Tools ✅
- [x] mci-about implementiert
- [x] mci-health-check implementiert
- [x] mci-update implementiert
- [x] mci-cleanup implementiert
- [x] mci-zram-setup implementiert
- [x] Modul 16_tools.sh erstellt

### Sprint 3: Systemd & Security ✅
- [x] System-Services (mci-zram, mci-health-monitor, mci-firstboot, mci-security-audit)
- [x] User-Services (mci-backup.timer, mci-wallpaper-day/night.timer)
- [x] AppArmor-Profile integriert (7 Profile)
- [x] Modprobe-Blacklists erstellt (3 Dateien)
- [x] Neue Tools: mci-security-audit, mci-health-monitor, mci-firstboot, mci-backup, mci-wallpaper-switch
- [x] Modul 17_systemd_services.sh erstellt

### Sprint 4: Dokumentation & Polish ✅
- [x] CLAUDE.md aktualisiert
- [x] Smoke-Tests erstellt (scripts/tests/smoke-tests.sh)
- [x] Flatpak-Liste für Firstboot erstellt
- [x] Desktop-Einträge für neue Tools erstellt
- [x] Projektplan aktualisiert

---

## 10. Anhang

### A. Vollständige MCI-Tools Liste (Host-System)

```
mci-about               mci-ai-chat             mci-ai-simple
mci-ai-stack            mci-ai-voice            mci-android-vm
mci-backup              mci-benchmark           mci-brew
mci-brew-install        mci-cleanup             mci-display-info
mci-docs-stack          mci-fido2-setup         mci-gpu-manager
mci-health-check        mci-io-scheduler        mci-launcher
mci-n8n                 mci-ollama-gpu-setup    mci-ollama-status
mci-open-webui          mci-pacstall            mci-performance
mci-perf-tuner          mci-process-priority    mci-profile
mci-restore             mci-security-audit      mci-steam-setup
mci-theme-switch        mci-update              mci-waydroid-setup
mci-zram-setup          mci-accessibility
```

### B. Sysctl-Parameter Referenz

Siehe: `/home/meik/Dokumente/debian-installer-master/MCI-COACHING-OS/VORLAGEN/MCI_Coaching_OS/12_Konfiguration/Systemd/sysctl.d/`

### C. AppArmor-Profile Referenz

Siehe: `/home/meik/Dokumente/debian-installer-master/MCI-COACHING-OS/VORLAGEN/MCI_Coaching_OS/02_Sicherheit/AppArmor_Profile/`

---

**Erstellt von:** Claude Opus 4.5
**Für:** MCI Coaching OS Projekt
**Lizenz:** GPL-3.0
