#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Dateisystem (Btrfs)
# ============================================================================
# Dieses Modul richtet das Btrfs-Dateisystem mit Subvolumes ein.
# Btrfs ist ein modernes Copy-on-Write Dateisystem mit Snapshot-Unterstützung.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Btrfs?
# ============================================================================
# Btrfs (B-Tree File System, ausgesprochen "Butter-FS") ist ein modernes
# Dateisystem für Linux mit vielen Vorteilen:
#
# 1. SUBVOLUMES: Wie Ordner, aber flexibler
#    ┌────────────────────────────────────────────────────────────┐
#    │                    Btrfs-Partition                         │
#    ├──────────────┬──────────────┬──────────────────────────────┤
#    │      @       │    @home     │           @swap              │
#    │   System     │  Benutzer-   │      Auslagerung             │
#    │   (/root,    │   daten      │      (Swapfile)              │
#    │   /etc...)   │   (/home)    │                              │
#    └──────────────┴──────────────┴──────────────────────────────┘
#
# 2. SNAPSHOTS: "Fotos" des Systems zu einem Zeitpunkt
#    - Vor einem Update: Snapshot erstellen
#    - Update geht schief: Zurück zum Snapshot!
#
# 3. KOMPRESSION: Daten werden automatisch komprimiert (zstd)
#    - Spart Platz auf der Festplatte
#    - Kann sogar schneller sein (weniger zu lesen)
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - root_device: Pfad zum Root-Gerät (evtl. /dev/mapper/root)
# - FSFLAGS: Btrfs-Mount-Optionen
# - SWAP_SIZE: Größe der Swap-Datei in GB
# - target: Mount-Punkt für das neue System

top_level_mount=/mnt/btrfs_top_level

# ============================================================================
# TOP-LEVEL SUBVOLUME MOUNTEN
# ============================================================================
# Zuerst mounten wir das "oberste" Subvolume (ID 5), um darauf
# weitere Subvolumes zu erstellen.
# ============================================================================

mount_top_level() {
    notify "Mounte Btrfs Top-Level Subvolume..."

    # Prüfen ob bereits gemountet
    if mountpoint -q "${top_level_mount}"; then
        echo "Top-Level bereits gemountet auf ${top_level_mount}"
        return 0
    fi

    mkdir -p ${top_level_mount}
    mount ${root_device} ${top_level_mount} -o rw,${FSFLAGS},subvolid=5,skip_balance

    success "Top-Level gemountet"
}

# ============================================================================
# SUBVOLUMES ERSTELLEN
# ============================================================================
# Wir erstellen drei Subvolumes:
# - @: Das Haupt-System (/, /etc, /var, etc.)
# - @home: Benutzer-Home-Verzeichnisse
# - @swap: Swap-Datei (falls konfiguriert)
# ============================================================================

create_subvolumes() {
    notify "Erstelle Btrfs-Subvolumes..."

    # Prüfen ob Bootstrap-Image vorhanden ist (beschleunigt Installation)
    if [ -e /root/btrfs1/mci_coaching_os_bootstrap ]; then
        if [ ! -f base_image_copied.txt ]; then
            notify "Kopiere Bootstrap-Image (beschleunigt Installation)..."
            btrfs send --compressed-data /root/btrfs1/mci_coaching_os_bootstrap | \
                pv -nb | \
                btrfs receive ${top_level_mount}

            # Snapshot zu @ umbenennen
            (cd "${top_level_mount}" || exit 1
             btrfs subvolume snapshot mci_coaching_os_bootstrap @
             btrfs subvolume delete mci_coaching_os_bootstrap)

            touch base_image_copied.txt
            success "Bootstrap-Image kopiert"
        fi
    elif [ ! -e ${top_level_mount}/@ ]; then
        # Kein Bootstrap-Image: @ Subvolume manuell erstellen
        btrfs subvolume create ${top_level_mount}/@
        success "@ Subvolume erstellt"
    else
        echo "@ Subvolume existiert bereits"
    fi

    # @home Subvolume (falls nicht existiert)
    if [ ! -e ${top_level_mount}/@home ]; then
        btrfs subvolume create ${top_level_mount}/@home
        success "@home Subvolume erstellt"
    fi

    # @swap Subvolume für Swap-Datei
    if [ ${SWAP_SIZE:-0} -gt 0 ]; then
        if [ ! -e ${top_level_mount}/@swap ]; then
            btrfs subvolume create ${top_level_mount}/@swap
            success "@swap Subvolume erstellt"
        fi
    fi
}

# ============================================================================
# SUBVOLUMES MOUNTEN
# ============================================================================
# Jetzt mounten wir die Subvolumes an den richtigen Stellen.
# ============================================================================

mount_subvolumes() {
    notify "Mounte Subvolumes..."

    # Target-Verzeichnis erstellen
    mkdir -p ${target}

    # @ (Root) mounten
    if ! mountpoint -q "${target}"; then
        mount ${root_device} ${target} -o rw,${FSFLAGS},subvol=@
        success "@ gemountet auf ${target}"
    fi

    # @home mounten
    mkdir -p ${target}/home
    if ! mountpoint -q "${target}/home"; then
        mount ${root_device} ${target}/home -o rw,${FSFLAGS},subvol=@home
        success "@home gemountet auf ${target}/home"
    fi

    # @swap mounten (falls vorhanden)
    if [ ${SWAP_SIZE:-0} -gt 0 ]; then
        mkdir -p ${target}/swap
        if ! mountpoint -q "${target}/swap"; then
            mount ${root_device} ${target}/swap -o rw,${FSFLAGS},subvol=@swap
            success "@swap gemountet auf ${target}/swap"
        fi
    fi
}

# ============================================================================
# SWAP-DATEI ERSTELLEN
# ============================================================================
# Btrfs hat besondere Anforderungen für Swap-Dateien:
# - No-COW (Copy-on-Write deaktiviert)
# - Keine Kompression
# ============================================================================

create_swapfile() {
    if [ ${SWAP_SIZE:-0} -eq 0 ]; then
        warn "Swap ist deaktiviert (SWAP_SIZE=0)"
        return 0
    fi

    local swapfile="${target}/swap/swapfile"

    if [ -f "${swapfile}" ]; then
        echo "Swap-Datei existiert bereits"
        return 0
    fi

    notify "Erstelle Swap-Datei (${SWAP_SIZE} GB)..."

    # Swap-Datei mit truncate erstellen (schnell!)
    truncate -s 0 "${swapfile}"

    # Btrfs-Attribute setzen (WICHTIG für Swap!)
    chattr +C "${swapfile}"  # No-COW

    # Größe setzen
    fallocate -l ${SWAP_SIZE}G "${swapfile}"

    # Berechtigungen setzen
    chmod 600 "${swapfile}"

    # Als Swap formatieren
    mkswap "${swapfile}"

    success "Swap-Datei erstellt (${SWAP_SIZE} GB)"
}

# ============================================================================
# BIND-MOUNTS EINRICHTEN
# ============================================================================
# Für chroot brauchen wir Zugriff auf /dev, /proc, /sys, etc.
# ============================================================================

setup_bind_mounts() {
    notify "Richte Bind-Mounts für chroot ein..."

    # Prüfen ob bereits eingerichtet
    if mountpoint -q "${target}/proc"; then
        echo "Bind-Mounts bereits eingerichtet"
        return 0
    fi

    mount -t proc none ${target}/proc
    mount --make-rslave --rbind /sys ${target}/sys
    mount --make-rslave --rbind /dev ${target}/dev
    mount --make-rslave --rbind /run ${target}/run

    success "Bind-Mounts eingerichtet"
}

# ============================================================================
# DATEISYSTEM-INFO ANZEIGEN
# ============================================================================

show_filesystem_info() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   DATEISYSTEM-ÜBERSICHT                        ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Btrfs-UUID: $(btrfs filesystem show ${root_device} 2>/dev/null | grep uuid | awk '{print $NF}')"
    echo ""
    echo "Subvolumes:"
    btrfs subvolume list ${top_level_mount} 2>/dev/null | head -5
    echo ""
    echo "Speicherplatz:"
    df -h ${target} | tail -1
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_filesystem() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║           SCHRITT 3: DATEISYSTEM EINRICHTEN                    ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    mount_top_level
    create_subvolumes
    mount_subvolumes
    create_swapfile
    setup_bind_mounts
    show_filesystem_info

    # Btrfs-UUID exportieren
    btrfs_uuid=$(lsblk -no UUID ${root_device})
    export btrfs_uuid
    export top_level_mount
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_filesystem
fi
