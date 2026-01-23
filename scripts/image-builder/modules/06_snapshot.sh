#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Snapshot erstellen
# ============================================================================
# Dieses Modul erstellt einen Btrfs-Snapshot des Basis-Images.
# Der Snapshot kann für zukünftige Builds wiederverwendet werden.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was sind Snapshots?
# ============================================================================
# Ein Snapshot ist wie ein "Foto" des aktuellen Zustands. Btrfs kann
# solche Snapshots sehr schnell und platzsparend erstellen.
#
# Vorteile:
# - Schnelleres Bauen bei Wiederholung
# - Weniger Download-Daten
# - Einfaches Zurücksetzen bei Fehlern
# ============================================================================

# ============================================================================
# AUFRÄUMEN VOR SNAPSHOT
# ============================================================================

cleanup_before_snapshot() {
    notify "Räume auf vor Snapshot-Erstellung..."

    # APT-Cache unmounten
    if mountpoint -q "${target}/var/cache/apt/archives"; then
        umount ${target}/var/cache/apt/archives
    fi

    # Unnötige Pakete entfernen
    chroot ${target}/ apt autoremove -y

    # Logs und temporäre Dateien löschen
    rm -f ${target}/etc/machine-id
    rm -f ${target}/etc/crypttab
    rm -f ${target}/var/log/*log
    rm -f ${target}/var/log/apt/*log

    success "Aufräumen abgeschlossen"
}

# ============================================================================
# SNAPSHOT ERSTELLEN UND SPEICHERN
# ============================================================================

create_snapshot() {
    # Nur beim ersten Mal
    if [ -f first_phase_done.txt ]; then
        echo "Snapshot bereits erstellt"
        return 0
    fi

    notify "Erstelle Btrfs-Snapshot..."

    # Snapshot im Top-Level erstellen
    (cd /mnt/btrfs1 && btrfs subvolume snapshot -r @ mci_coaching_os_bootstrap)

    # Cache-Verzeichnis erstellen
    mkdir -p "$(dirname "$BOOTSTRAP_IMAGE")"

    # Snapshot speichern (falls noch nicht vorhanden)
    if [ ! -f "$BOOTSTRAP_IMAGE" ]; then
        notify "Speichere Bootstrap-Image nach $BOOTSTRAP_IMAGE..."
        btrfs send --compressed-data /mnt/btrfs1/mci_coaching_os_bootstrap > $BOOTSTRAP_IMAGE
        success "Bootstrap-Image gespeichert (beschleunigt zukünftige Builds)"
    fi

    touch first_phase_done.txt
    success "Snapshot erstellt"
}

# ============================================================================
# APT-CACHE WIEDER MOUNTEN
# ============================================================================

remount_apt_cache() {
    if ! mountpoint -q "${target}/var/cache/apt/archives"; then
        notify "Mounte APT-Cache wieder..."
        mount /var/cache/apt/archives ${target}/var/cache/apt/archives -o bind
    fi
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

create_base_snapshot() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 6: SNAPSHOT ERSTELLEN                       ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    cleanup_before_snapshot
    create_snapshot
    remount_apt_cache

    success "Snapshot-Erstellung abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    create_base_snapshot
fi
