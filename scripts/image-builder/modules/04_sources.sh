#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: APT-Paketquellen
# ============================================================================
# Dieses Modul konfiguriert die Debian-Paketquellen für das Image.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was sind Paketquellen?
# ============================================================================
# Linux installiert Programme aus "Repositories" (Paketquellen).
# Das sind Server im Internet mit Tausenden von Programmen.
#
# Wir konfigurieren Debian Testing (Rolling Release) für aktuellste Software.
# Testing enthält immer das neueste KDE Plasma 6!
# ============================================================================

# ============================================================================
# SOURCES.LIST KONFIGURIEREN
# ============================================================================

setup_sources_list() {
    notify "Konfiguriere Debian-Paketquellen..."

    rm -f ${target}/etc/apt/sources.list
    mkdir -p ${target}/etc/apt/sources.list.d

    cat <<EOF > ${target}/etc/apt/sources.list
# ============================================================================
# MCI Coaching OS - Debian Testing (Rolling Release)
# ============================================================================
# Generiert am: $(date +%Y-%m-%d)
# Debian Testing - Immer aktuell mit neuester Software
# ============================================================================

# Haupt-Repository
deb https://deb.debian.org/debian/ testing contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian/ testing contrib main non-free non-free-firmware

# Updates
deb https://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware

# Sicherheitsupdates
deb https://deb.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
EOF

    # Alte Konfigurationen entfernen
    rm -f ${target}/etc/apt/sources.list.d/debian.sources
    rm -f ${target}/etc/apt/sources.list.d/debian-backports.sources

    success "Paketquellen konfiguriert"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_sources() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 4: PAKETQUELLEN KONFIGURIEREN               ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    setup_sources_list

    success "Paketquellen konfiguriert"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_sources
fi
