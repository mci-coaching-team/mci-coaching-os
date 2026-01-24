#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Partitionierung
# ============================================================================
# Dieses Modul erstellt die Partitionen auf dem Zielgerät.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Partitionierung?
# ============================================================================
# Eine Festplatte ist wie ein großes Regal. Partitionieren bedeutet,
# Trennwände einzuziehen, um verschiedene Bereiche zu schaffen:
#
# ┌─────────────────────────────────────────────────────────────┐
# │                   PARTITIONS-LAYOUT                         │
# ├────────────────────┬────────────────────────────────────────┤
# │  EFI (300 MB)      │  Root-Partition (Rest)                 │
# │  FAT32             │  Btrfs                                 │
# │  Bootloader        │  System + KDE + Installer              │
# └────────────────────┴────────────────────────────────────────┘
# ============================================================================

# ============================================================================
# WARNUNG ANZEIGEN
# ============================================================================

confirm_partition() {
    if ! yesno_dialog "ACHTUNG: Datenträger löschen?" \
"Der Datenträger ${DISK} wird jetzt partitioniert.

╔══════════════════════════════════════════════════════════════════╗
║  WARNUNG: ALLE DATEN AUF ${DISK} WERDEN GELÖSCHT!  ║
╚══════════════════════════════════════════════════════════════════╝

FÜR SCHÜLER: Was ist Partitionieren?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Eine Festplatte ist wie ein großes Regal. Partitionieren bedeutet,
Trennwände einzuziehen, um verschiedene Bereiche zu schaffen:
- EFI-Partition: Hier liegt der Bootloader (startet das System)
- Root-Partition: Hier liegt das Linux-Betriebssystem

Möchtest du fortfahren?"; then
        echo "Abbruch durch Benutzer"
        exit 1
    fi
}

# ============================================================================
# REPART-KONFIGURATION ERSTELLEN
# ============================================================================

create_repart_config() {
    notify "Erstelle Partitionskonfiguration..."

    # Verzeichnisse erstellen mit Fehlerbehandlung
    if ! mkdir -p /mnt/btrfs1; then
        error "Konnte /mnt/btrfs1 nicht erstellen!"
        return 1
    fi
    if ! mkdir -p "${target}/home"; then
        error "Konnte ${target}/home nicht erstellen!"
        return 1
    fi

    rm -rf repart.d
    if ! mkdir -p repart.d; then
        error "Konnte repart.d nicht erstellen!"
        return 1
    fi

    # EFI-Partition
    if ! cat <<EOF > repart.d/01_efi.conf
[Partition]
Type=esp
UUID=${efi_uuid}
SizeMinBytes=300M
SizeMaxBytes=300M
Format=vfat
EOF
    then
        error "Konnte EFI-Konfiguration nicht schreiben!"
        return 1
    fi

    # Root-Partition
    if ! cat <<EOF > repart.d/02_baseImage.conf
[Partition]
Type=root
Label=MCI Coaching OS Installer
UUID=${installer_image_uuid}
SizeMinBytes=200M
Format=btrfs
MakeDirectories=/@ /@swap /@home
Subvolumes=/@ /@swap /@home
GrowFileSystem=on
Encrypt=off
EOF
    then
        error "Konnte Root-Konfiguration nicht schreiben!"
        return 1
    fi

    success "Partitionskonfiguration erstellt"
}

# ============================================================================
# PARTITIONIERUNG DURCHFÜHREN
# ============================================================================

run_partitioning() {
    # Prüfen ob Zielgerät existiert
    if [ ! -b "${DISK}" ]; then
        error "Zielgerät ${DISK} existiert nicht oder ist kein Block-Device!"
        error "Verfügbare Geräte:"
        lsblk -d -o NAME,SIZE,TYPE 2>/dev/null || true
        return 1
    fi

    # Prüfen ob Gerät gemountet ist
    if grep -qs "${DISK}" /proc/mounts; then
        error "Zielgerät ${DISK} ist noch gemountet!"
        error "Bitte erst unmounten mit: umount ${DISK}*"
        return 1
    fi

    # Disk nur einmal löschen
    if [ ! -f disk_wiped.txt ]; then
        notify "Lösche alle Partitionen auf ${DISK}..."
        if ! wipefs --all "${DISK}"; then
            error "Konnte Partitionstabelle nicht löschen!"
            return 1
        fi
        touch disk_wiped.txt
    fi

    notify "Partitioniere ${DISK}..."

    # sector-size: Workaround für Bug in systemd < 258
    if ! systemd-repart --sector-size=512 --empty=allow --no-pager \
        --definitions=repart.d --dry-run=no "${DISK}"; then
        error "systemd-repart fehlgeschlagen!"
        return 1
    fi

    success "Partitionierung abgeschlossen"
}

# ============================================================================
# DATEISYSTEME MOUNTEN
# ============================================================================

mount_filesystems() {
    # Top-Level Subvolume mounten
    if mountpoint -q "/mnt/btrfs1"; then
        echo "Top-Level Subvolume bereits gemountet auf /mnt/btrfs1"
    else
        notify "Mounte Top-Level Subvolume auf /mnt/btrfs1..."
        mkdir -p /mnt/btrfs1
        mount "${root_device}" /mnt/btrfs1 -o ${FSFLAGS},subvolid=5
    fi

    # Bootstrap-Image einspielen falls vorhanden
    if [ -f "$BOOTSTRAP_IMAGE" ]; then
        notify "Spiele Bootstrap-Image ein..."
        btrfs receive -f $BOOTSTRAP_IMAGE /mnt/btrfs1/
        (cd /mnt/btrfs1 && \
            btrfs subvolume delete @ && \
            btrfs subvolume snapshot mci_coaching_os_bootstrap @ && \
            btrfs subvolume delete mci_coaching_os_bootstrap)
        success "Bootstrap-Image eingespielt"
    fi

    # Root und Home Subvolumes mounten
    if mountpoint -q "${target}"; then
        echo "Root Subvolume bereits gemountet auf ${target}"
    else
        notify "Mounte Root und Home Subvolumes auf ${target}..."
        mkdir -p ${target}
        mount "${root_device}" ${target} -o ${FSFLAGS},subvol=@
        mkdir -p ${target}/home
        mount "${root_device}" ${target}/home -o ${FSFLAGS},subvol=@home
    fi

    # APT-Cache teilen
    mkdir -p ${target}/var/cache/apt/archives
    if ! mountpoint -q "${target}/var/cache/apt/archives"; then
        notify "Mounte APT-Cache..."
        mount /var/cache/apt/archives ${target}/var/cache/apt/archives -o bind
    fi

    success "Dateisysteme gemountet"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

partition_disk() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 2: DATENTRÄGER PARTITIONIEREN               ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    confirm_partition
    create_repart_config
    run_partitioning
    mount_filesystems

    success "Partitionierung abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    partition_disk
fi
