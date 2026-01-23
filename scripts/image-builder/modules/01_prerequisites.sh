#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Voraussetzungen
# ============================================================================
# Dieses Modul installiert alle benötigten Pakete für den Image Builder.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was brauchen wir?
# ============================================================================
# Um ein Image zu erstellen, brauchen wir spezielle Werkzeuge:
#
# ┌─────────────────────────────────────────────────────────────┐
# │  Werkzeug        │  Funktion                                │
# ├──────────────────┼──────────────────────────────────────────┤
# │  btrfs-progs     │  Btrfs-Dateisystem-Werkzeuge             │
# │  debootstrap     │  Installiert Debian von Grund auf        │
# │  dosfstools      │  Erstellt FAT32 für EFI-Partition        │
# │  golang-go       │  Kompiliert den Backend-Server           │
# │  npm             │  Baut das Frontend                       │
# │  systemd-repart  │  Erstellt Partitionen automatisch        │
# │  whiptail        │  Zeigt interaktive Dialoge               │
# └──────────────────┴──────────────────────────────────────────┘
# ============================================================================

# ============================================================================
# WILLKOMMEN-DIALOG
# ============================================================================

show_welcome() {
    info_dialog "MCI Coaching OS - Image Builder" \
"Willkommen zum MCI Coaching OS Image Builder!

Was wird jetzt passieren?
━━━━━━━━━━━━━━━━━━━━━━━━
1. Benötigte Programme werden installiert
2. Der Datenträger ${DISK} wird partitioniert
3. Ein minimales Debian-System wird installiert
4. KDE Plasma 6 Desktop wird hinzugefügt
5. Der Installer und Lernmaterialien werden kopiert
6. Das Image wird bootfähig gemacht

HINWEIS: Dieser Vorgang kann 30-60 Minuten dauern.

Drücke OK, um fortzufahren."
}

# ============================================================================
# PAKETE INSTALLIEREN
# ============================================================================

install_build_dependencies() {
    notify "Installiere benötigte Pakete..."

    apt update -y
    DEBIAN_FRONTEND=noninteractive apt install -y \
        btrfs-progs \
        debootstrap \
        dosfstools \
        golang-go \
        npm \
        systemd-repart \
        uuid-runtime \
        whiptail \
        pv

    success "Build-Abhängigkeiten installiert"
}

# ============================================================================
# UUIDs GENERIEREN
# ============================================================================

generate_uuids() {
    notify "Generiere Partitions-UUIDs..."

    load_or_generate_uuids

    success "UUIDs generiert: EFI=${efi_uuid:0:8}..., Root=${installer_image_uuid:0:8}..."
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

check_prerequisites() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 1: VORAUSSETZUNGEN PRÜFEN                   ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    check_root
    show_welcome
    install_build_dependencies
    generate_uuids

    success "Voraussetzungen erfüllt"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    check_prerequisites
fi
