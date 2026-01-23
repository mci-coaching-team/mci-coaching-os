#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: APT-Paketquellen
# ============================================================================
# Dieses Modul konfiguriert die Debian-Paketquellen (sources.list).
# Es verwendet Debian Testing (Rolling Release) für aktuelles KDE Plasma 6.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was sind Paketquellen?
# ============================================================================
# Linux installiert Programme aus "Repositories" (Paketquellen).
# Das sind Server im Internet, die Tausende von Programmen bereitstellen.
#
# Vorteile gegenüber Windows:
#   - Zentrale Verwaltung aller Programme
#   - Automatische Updates für alles
#   - Geprüfte Software (weniger Malware-Risiko)
#   - Ein Befehl installiert alles: apt install <programm>
#
# Debian Testing (Rolling Release):
# ┌─────────────────────────────────────────────────────────────┐
# │  Testing enthält immer die neueste Software                 │
# ├─────────────────────────────────────────────────────────────┤
# │  - Aktuelles KDE Plasma 6 (neueste Version)                 │
# │  - Neue Pakete nach 2-10 Tagen Testing                      │
# │  - Guter Kompromiss: Aktuell UND stabil                     │
# │  - Ideal für Entwicklung und Lernen                         │
# └─────────────────────────────────────────────────────────────┘
#
# Wir verwenden Testing für aktuelles KDE Plasma 6!
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - SHARE_APT_ARCHIVE: true/false für geteilten APT-Cache

# ============================================================================
# SOURCES.LIST ERSTELLEN
# ============================================================================
# Konfiguriert die Debian-Paketquellen für Testing (Rolling Release).
# Testing enthält immer die neueste Software inkl. KDE Plasma 6.
# ============================================================================

setup_sources_list() {
    notify "Konfiguriere Debian-Paketquellen..."

    # Alte Konfigurationen entfernen
    rm -f ${target}/etc/apt/sources.list
    rm -f ${target}/etc/apt/sources.list.d/debian.sources
    rm -f ${target}/etc/apt/sources.list.d/debian-backports.sources
    mkdir -p ${target}/etc/apt/sources.list.d

    # Klassisches sources.list Format für Debian Testing (Rolling Release)
    cat <<EOF > ${target}/etc/apt/sources.list
# ============================================================================
# MCI Coaching OS - Debian Testing (Rolling Release)
# ============================================================================
# Generiert am: $(date +%Y-%m-%d)
# Debian Testing - Immer aktuell mit neuster Software
# ============================================================================
#
# FÜR SCHÜLER: Was bedeuten diese Zeilen?
# - deb: Binärpakete (fertige Programme)
# - https://...: Sichere Verbindung zum Server
# - testing: Die Rolling-Release-Version von Debian
# - contrib/main/non-free: Verschiedene Paket-Kategorien
#   - main: 100% freie Software
#   - contrib: Freie Software mit unfreien Abhängigkeiten
#   - non-free: Unfreie Software (z.B. NVIDIA-Treiber)
#   - non-free-firmware: Hardwaretreiber
#
# Warum Testing?
# - Enthält immer die neueste Software (z.B. KDE Plasma 6)
# - Neue Pakete nach 2-10 Tagen Testing in Unstable
# - Guter Kompromiss zwischen aktuell UND stabil
# ============================================================================

# Haupt-Repository - Alle Programme
deb https://deb.debian.org/debian/ testing contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian/ testing contrib main non-free non-free-firmware

# Updates - Dringende Fehlerbehebungen
deb https://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware

# Sicherheitsupdates - Kritische Patches
deb https://deb.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
EOF

    success "sources.list konfiguriert"
}

# ============================================================================
# APT-CACHE EINRICHTEN
# ============================================================================
# Optional: APT-Cache zwischen Host und Ziel teilen für schnellere
# Installation (nützlich bei wiederholten Installationen).
# ============================================================================

setup_apt_cache() {
    if [ "$SHARE_APT_ARCHIVE" != "true" ]; then
        return 0
    fi

    # Prüfen ob bereits gemountet
    if mountpoint -q "${target}/var/cache/apt/archives"; then
        echo "APT-Cache bereits gemountet"
        return 0
    fi

    notify "Teile APT-Cache mit Zielsystem..."

    mkdir -p ${target}/var/cache/apt/archives
    mount /var/cache/apt/archives ${target}/var/cache/apt/archives -o bind

    success "APT-Cache gemountet"
}

# ============================================================================
# 32-BIT ARCHITEKTUR AKTIVIEREN
# ============================================================================
# Einige Programme (z.B. Steam, Wine) benötigen 32-Bit-Bibliotheken.
# Diese müssen explizit aktiviert werden auf 64-Bit-Systemen.
# ============================================================================

enable_multiarch() {
    notify "Aktiviere 32-Bit Unterstützung (i386)..."

    chroot ${target}/ dpkg --add-architecture i386

    success "32-Bit Architektur aktiviert"
}

# ============================================================================
# PAKETLISTEN AKTUALISIEREN
# ============================================================================
# Nach dem Einrichten der Quellen müssen die Paketlisten heruntergeladen
# werden, damit apt weiß, welche Pakete verfügbar sind.
# ============================================================================

update_package_lists() {
    notify "Aktualisiere Paketlisten..."

    chroot ${target}/ apt update -y

    success "Paketlisten aktualisiert"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_sources_info() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   PAKETQUELLEN-ÜBERSICHT                       ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Konfigurierte Repositories:"
    grep -v "^#" ${target}/etc/apt/sources.list | grep -v "^$" | head -5
    echo ""
    echo "Verfügbare Pakete: $(chroot ${target}/ apt-cache pkgnames 2>/dev/null | wc -l)"
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_sources() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 5: PAKETQUELLEN KONFIGURIEREN               ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    setup_sources_list
    setup_apt_cache
    enable_multiarch
    update_package_lists
    show_sources_info

    log "Sources-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_sources
fi
