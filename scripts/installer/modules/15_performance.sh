#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Performance-Optimierungen
# ============================================================================
# Dieses Modul installiert Performance-Optimierungen:
# - ZRAM komprimiertes Swap im RAM
# - Sysctl Performance-Parameter (BBR, VM-Tuning)
# - Sysctl Security-Parameter (DSGVO-konform)
# - I/O-Scheduler-Optimierung
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FUER SCHUELER: Was sind Performance-Optimierungen?
# ============================================================================
# Computer koennen schneller oder langsamer laufen, je nach Einstellungen.
# Dieses Modul optimiert:
#
# ┌─────────────────────────────────────────────────────────────┐
# │  Optimierung        │  Effekt                               │
# ├─────────────────────┼───────────────────────────────────────┤
# │  ZRAM               │  Mehr Programme gleichzeitig oeffnen  │
# │  BBR                │  Schnellere Downloads/Uploads         │
# │  I/O-Scheduler      │  Schnellere Festplattenzugriffe       │
# │  VM-Tuning          │  Bessere Speichernutzung              │
# └─────────────────────┴───────────────────────────────────────┘
#
# Diese Einstellungen machen deinen Computer spuerbar schneller!
# ============================================================================

# Dieses Modul benoetigt folgende Variablen:
# - target: Mount-Punkt fuer das neue System
# - ENABLE_PERFORMANCE_TUNING: true/false (Standard: true)

# ============================================================================
# ZRAM INSTALLATION
# ============================================================================
# ZRAM erstellt komprimierten Swap im RAM - viel schneller als Festplatte!

install_zram() {
    if [ "${ENABLE_PERFORMANCE_TUNING:-true}" != "true" ]; then
        return 0
    fi

    notify "Installiere ZRAM-Konfiguration..."

    # Paket zstd installieren (fuer beste Kompression)
    chroot "${target}/" apt install -y zstd 2>/dev/null || true

    # ZRAM-Konfiguration kopieren
    local src_config="/usr/share/mci-coaching-os/performance/zram-config"
    local dest_config="${target}/etc/default/zram-config"

    if [ -f "$src_config" ]; then
        cp "$src_config" "$dest_config"
    else
        # Fallback: Konfiguration direkt erstellen
        mkdir -p "${target}/etc/default"
        cat > "$dest_config" <<'EOF'
# MCI Coaching OS - ZRAM Konfiguration
ZRAM_ENABLED=yes
ZRAM_ALGORITHM=zstd
ZRAM_PERCENTAGE=50
ZRAM_DEVICES=1
ZRAM_PRIORITY=32767
ZRAM_SWAPPINESS=180
ZRAM_PAGE_CLUSTER=0
EOF
    fi

    # mci-zram-setup Skript kopieren
    local src_script="/usr/share/mci-coaching-os/performance/mci-zram-setup"
    local dest_script="${target}/usr/local/bin/mci-zram-setup"

    mkdir -p "${target}/usr/local/bin"

    if [ -f "$src_script" ]; then
        cp "$src_script" "$dest_script"
    else
        # Fallback: Skript ist bereits in installer-files vorhanden
        if [ -f "${target}/usr/local/bin/mci-zram-setup" ]; then
            : # Bereits vorhanden
        else
            warn "mci-zram-setup nicht gefunden"
            return 0
        fi
    fi

    chmod +x "$dest_script"

    # Systemd-Service kopieren
    local src_service="/usr/share/mci-coaching-os/performance/mci-zram.service"
    local dest_service="${target}/etc/systemd/system/mci-zram.service"

    mkdir -p "${target}/etc/systemd/system"

    if [ -f "$src_service" ]; then
        cp "$src_service" "$dest_service"
    else
        # Fallback: Service ist bereits in installer-files vorhanden
        if [ -f "${target}/etc/systemd/system/mci-zram.service" ]; then
            : # Bereits vorhanden
        else
            warn "mci-zram.service nicht gefunden"
            return 0
        fi
    fi

    # Service aktivieren
    chroot "${target}/" systemctl enable mci-zram.service 2>/dev/null || true

    success "ZRAM-Konfiguration installiert"
}

# ============================================================================
# SYSCTL PERFORMANCE-PARAMETER
# ============================================================================
# Kernel-Parameter fuer bessere Desktop-Performance

install_sysctl_performance() {
    if [ "${ENABLE_PERFORMANCE_TUNING:-true}" != "true" ]; then
        return 0
    fi

    notify "Installiere Performance-Kernel-Parameter..."

    mkdir -p "${target}/etc/sysctl.d"

    cat > "${target}/etc/sysctl.d/99-mci-performance.conf" <<'EOF'
# ============================================================================
# MCI Coaching OS - Performance-Kernel-Parameter
# ============================================================================
# Diese Parameter optimieren das System fuer Desktop-Nutzung.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
# ============================================================================

# ----------------------------------------------------------------------------
# SPEICHER-MANAGEMENT (optimiert fuer ZRAM)
# ----------------------------------------------------------------------------

# Swappiness: Wie aggressiv der Kernel Swap nutzt
# 180 = Aggressiv (optimal fuer ZRAM, da sehr schnell)
# Standard ohne ZRAM waere 60
vm.swappiness = 180

# VFS Cache Pressure: Wie schnell Inode/Dentry-Cache freigegeben wird
# 50 = Weniger aggressiv (behaelt mehr im Cache)
vm.vfs_cache_pressure = 50

# Dirty Ratio: Prozentsatz des RAM fuer "dirty" Daten vor Schreibzwang
# 10% = Frueheres Schreiben (stabiler)
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5

# Dirty Writeback: Wie oft "dirty" Daten geschrieben werden
vm.dirty_writeback_centisecs = 1500
vm.dirty_expire_centisecs = 3000

# Page Cluster: Anzahl Pages pro Swap-Operation
# 0 = Einzelne Pages (optimal fuer ZRAM)
vm.page-cluster = 0

# Compaction: Speicherdefragmentierung
vm.compaction_proactiveness = 20

# Watermark: Speicherreservierung
vm.watermark_scale_factor = 200

# Zone Reclaim: NUMA-Speicherverwaltung
# 0 = Deaktiviert (besser fuer Desktop)
vm.zone_reclaim_mode = 0

# ----------------------------------------------------------------------------
# NETZWERK-OPTIMIERUNG (BBR)
# ----------------------------------------------------------------------------

# TCP Congestion Control: BBR fuer bessere Netzwerk-Performance
# BBR (Bottleneck Bandwidth and RTT) ist Googles moderner Algorithmus
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr

# TCP Fast Open: Schnellerer Verbindungsaufbau
net.ipv4.tcp_fastopen = 3

# Netzwerk-Buffer vergroessern
net.core.rmem_max = 33554432
net.core.wmem_max = 33554432
net.core.somaxconn = 8192
net.core.netdev_max_backlog = 16384

# TCP Keepalive (schnellere Erkennung von toten Verbindungen)
net.ipv4.tcp_keepalive_time = 600
net.ipv4.tcp_fin_timeout = 20

# TCP Reuse (Wiederverwendung von TIME_WAIT Sockets)
net.ipv4.tcp_tw_reuse = 1

# MTU Probing (automatische MTU-Erkennung)
net.ipv4.tcp_mtu_probing = 1

# ----------------------------------------------------------------------------
# SCHEDULER-OPTIMIERUNG
# ----------------------------------------------------------------------------

# Autogroup: Gruppiert Prozesse nach TTY (bessere Interaktivitaet)
kernel.sched_autogroup_enabled = 1

# Migration Cost: Wie "teuer" es ist, einen Prozess auf anderen CPU-Kern zu verschieben
kernel.sched_migration_cost_ns = 5000000

# ----------------------------------------------------------------------------
# DATEISYSTEM UND I/O
# ----------------------------------------------------------------------------

# AIO: Maximale asynchrone I/O-Operationen
fs.aio-max-nr = 1048576

# File Max: Maximale Anzahl offener Dateien
fs.file-max = 2097152

# Inotify: Fuer Dateisystem-Ueberwachung (IDEs, Dateimanager)
fs.inotify.max_user_watches = 524288
fs.inotify.max_user_instances = 1024

# ----------------------------------------------------------------------------
# SYSTEM-VERHALTEN
# ----------------------------------------------------------------------------

# Panic: Neustart nach 10 Sekunden bei Kernel-Panic
kernel.panic = 10
kernel.panic_on_oops = 1

# SysRq: Notfall-Tastenkombinationen (eingeschraenkt)
# 176 = sync + remount-ro + reboot erlaubt
kernel.sysrq = 176
EOF

    success "Performance-Kernel-Parameter installiert"
}

# ============================================================================
# SYSCTL SECURITY-PARAMETER (DSGVO-konform)
# ============================================================================
# Kernel-Haertung fuer bessere Sicherheit

install_sysctl_security() {
    if [ "${ENABLE_PERFORMANCE_TUNING:-true}" != "true" ]; then
        return 0
    fi

    notify "Installiere Security-Kernel-Parameter..."

    cat > "${target}/etc/sysctl.d/99-mci-security.conf" <<'EOF'
# ============================================================================
# MCI Coaching OS - Security-Kernel-Parameter (DSGVO-konform)
# ============================================================================
# Diese Parameter haerten den Kernel gegen Angriffe.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
# ============================================================================

# ----------------------------------------------------------------------------
# KERNEL-HAERTUNG
# ----------------------------------------------------------------------------

# ASLR (Address Space Layout Randomization): Maximum
# Erschwert Angriffe durch zufaellige Speicheradressen
kernel.randomize_va_space = 2

# Kernel-Pointer verstecken (verhindert Informationsleck)
kernel.kptr_restrict = 2

# dmesg nur fuer root (verhindert Informationsleck)
kernel.dmesg_restrict = 1

# Perf-Events einschraenken (verhindert Seitenkanalangriffe)
kernel.perf_event_paranoid = 3
kernel.perf_cpu_time_max_percent = 1

# ptrace einschraenken (verhindert Prozess-Debugging durch andere User)
# 2 = Nur root darf ptrace verwenden
kernel.yama.ptrace_scope = 2

# BPF einschraenken (verhindert unprivilegierten Kernel-Zugriff)
kernel.unprivileged_bpf_disabled = 1
net.core.bpf_jit_harden = 2

# Kexec deaktivieren (verhindert Kernel-Austausch zur Laufzeit)
kernel.kexec_load_disabled = 1

# Core Dumps deaktivieren (verhindert Speicher-Dumps)
kernel.core_uses_pid = 1
kernel.core_pattern = |/bin/false
fs.suid_dumpable = 0

# Legacy TIOCSTI deaktivieren (Terminal-Injection verhindern)
dev.tty.legacy_tiocsti = 0

# ----------------------------------------------------------------------------
# DATEISYSTEM-SCHUTZ
# ----------------------------------------------------------------------------

# Hardlink/Symlink-Schutz
fs.protected_hardlinks = 1
fs.protected_symlinks = 1

# FIFO/Regular File Schutz
fs.protected_fifos = 2
fs.protected_regular = 2

# ----------------------------------------------------------------------------
# NETZWERK-SICHERHEIT (IPv4)
# ----------------------------------------------------------------------------

# IP Forwarding deaktivieren (kein Router)
net.ipv4.ip_forward = 0

# Source Routing deaktivieren (verhindert IP-Spoofing)
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0

# ICMP Redirects deaktivieren (verhindert Man-in-the-Middle)
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0

# Reverse Path Filtering (verhindert IP-Spoofing)
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# ICMP-Schutz
net.ipv4.icmp_ignore_bogus_error_responses = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1

# SYN Cookies (DDoS-Schutz)
net.ipv4.tcp_syncookies = 1

# Martian Packets loggen (Debugging)
net.ipv4.conf.all.log_martians = 1

# RFC 1337 (TIME_WAIT Assassination)
net.ipv4.tcp_rfc1337 = 1

# ----------------------------------------------------------------------------
# NETZWERK-SICHERHEIT (IPv6)
# ----------------------------------------------------------------------------

# Source Routing deaktivieren
net.ipv6.conf.all.accept_source_route = 0
net.ipv6.conf.default.accept_source_route = 0

# ICMP Redirects deaktivieren
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0

# Router Advertisements deaktivieren (wenn nicht benoetigt)
net.ipv6.conf.all.accept_ra = 0
net.ipv6.conf.default.accept_ra = 0

# ----------------------------------------------------------------------------
# MMAP-RANDOMIZATION
# ----------------------------------------------------------------------------

# Erhoehte Entropie fuer ASLR
vm.mmap_rnd_bits = 32
vm.mmap_rnd_compat_bits = 16
EOF

    success "Security-Kernel-Parameter installiert"
}

# ============================================================================
# I/O-SCHEDULER OPTIMIERUNG
# ============================================================================
# Automatische Erkennung des optimalen I/O-Schedulers

install_io_scheduler() {
    if [ "${ENABLE_PERFORMANCE_TUNING:-true}" != "true" ]; then
        return 0
    fi

    notify "Installiere I/O-Scheduler-Optimierung..."

    mkdir -p "${target}/etc/udev/rules.d"

    cat > "${target}/etc/udev/rules.d/60-mci-io-scheduler.rules" <<'EOF'
# ============================================================================
# MCI Coaching OS - I/O-Scheduler udev-Regeln
# ============================================================================
# Setzt automatisch den optimalen I/O-Scheduler je nach Geraetetyp.
#
# NVMe:  none     (Controller optimiert bereits)
# SSD:   mq-deadline (niedrige Latenz)
# HDD:   bfq      (faire Bandbreitenverteilung)
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
# ============================================================================

# NVMe-Geraete: Scheduler 'none' (NVMe-Controller ist bereits optimiert)
ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}="none"

# SATA/SCSI SSDs: Scheduler 'mq-deadline' (niedrige Latenz)
ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"

# SATA/SCSI HDDs: Scheduler 'bfq' (faire Bandbreite, gut fuer Desktop)
ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"

# Virtuelle Geraete (VMs): Scheduler 'none' oder 'mq-deadline'
ACTION=="add|change", KERNEL=="vd[a-z]", ATTR{queue/scheduler}="none"
EOF

    success "I/O-Scheduler-Regeln installiert"
}

# ============================================================================
# MODPROBE BLACKLIST (Sicherheit)
# ============================================================================
# Deaktiviert ungenutzte/unsichere Kernel-Module

install_modprobe_blacklist() {
    if [ "${ENABLE_PERFORMANCE_TUNING:-true}" != "true" ]; then
        return 0
    fi

    notify "Installiere Kernel-Modul-Blacklist..."

    mkdir -p "${target}/etc/modprobe.d"

    cat > "${target}/etc/modprobe.d/mci-blacklist.conf" <<'EOF'
# ============================================================================
# MCI Coaching OS - Kernel-Modul-Blacklist
# ============================================================================
# Deaktiviert ungenutzte Dateisysteme (reduziert Angriffsflaeche).
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
# ============================================================================

# Ungenutzte/veraltete Dateisysteme
blacklist ufs
blacklist qnx4
blacklist hfsplus
blacklist hfs
blacklist minix
blacklist jfs
blacklist freevxfs
blacklist cramfs
blacklist udf

# Ungenutzte Netzwerk-Protokolle
blacklist dccp
blacklist sctp
blacklist rds
blacklist tipc

# Firewire (Sicherheitsrisiko durch DMA)
blacklist firewire-core
blacklist firewire-ohci
blacklist firewire-sbp2
EOF

    success "Kernel-Modul-Blacklist installiert"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_performance_info() {
    echo ""
    echo "=========================================================================="
    echo "              PERFORMANCE-OPTIMIERUNGEN INSTALLIERT"
    echo "=========================================================================="
    echo ""
    echo "Installierte Komponenten:"
    echo ""
    echo "  ZRAM (komprimiertes RAM-Swap):"
    echo "    - Algorithmus: zstd (beste Kompression)"
    echo "    - Groesse: 50% des RAM"
    echo "    - Prioritaet: 32767 (vor Festplatten-Swap)"
    echo "    - Service: mci-zram.service (automatisch beim Boot)"
    echo ""
    echo "  Kernel-Parameter:"
    echo "    - Swappiness: 180 (optimal fuer ZRAM)"
    echo "    - TCP BBR: Schnellere Netzwerk-Verbindungen"
    echo "    - ASLR: Maximale Sicherheit"
    echo ""
    echo "  I/O-Scheduler:"
    echo "    - NVMe: none (Controller-optimiert)"
    echo "    - SSD: mq-deadline (niedrige Latenz)"
    echo "    - HDD: bfq (faire Bandbreite)"
    echo ""
    echo "Status pruefen nach dem ersten Boot:"
    echo "    zramctl                    # ZRAM-Status"
    echo "    sysctl vm.swappiness       # Swappiness-Wert"
    echo "    cat /proc/swaps            # Swap-Uebersicht"
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_performance() {
    echo ""
    echo "=========================================================================="
    echo "         SCHRITT 15: PERFORMANCE-OPTIMIERUNGEN INSTALLIEREN"
    echo "=========================================================================="
    echo ""

    install_zram
    install_sysctl_performance
    install_sysctl_security
    install_io_scheduler
    install_modprobe_blacklist
    show_performance_info

    log "Performance-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgefuehrt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_performance
fi
