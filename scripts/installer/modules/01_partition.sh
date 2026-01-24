#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Partitionierung
# ============================================================================
# Dieses Modul partitioniert die Zielfestplatte mit systemd-repart.
# Es erstellt zwei Partitionen: EFI (Boot) und Root (System).
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Partitionierung?
# ============================================================================
# Eine Festplatte ist wie ein großes Grundstück. Partitionierung bedeutet,
# dieses Grundstück in Parzellen aufzuteilen:
#
# ┌─────────────────────────────────────────────────────────────┐
# │                      Festplatte (z.B. 500 GB)               │
# ├─────────────┬───────────────────────────────────────────────┤
# │ EFI (1 GB)  │           Root-Partition (Rest)               │
# │ Boot-Loader │  Linux-System, Programme, Daten               │
# │ FAT32       │  Btrfs (verschlüsselt mit LUKS)               │
# └─────────────┴───────────────────────────────────────────────┘
#
# Wichtige Begriffe:
# - EFI: Extensible Firmware Interface - startet das Betriebssystem
# - LUKS: Linux Unified Key Setup - Verschlüsselung
# - Btrfs: B-Tree File System - modernes Dateisystem mit Snapshots
# ============================================================================

# Dieses Modul benötigt folgende Variablen aus 00_config.sh:
# - DISK: Zielfestplatte (z.B. /dev/sda)
# - DISABLE_LUKS: true/false für Verschlüsselung
# - ENABLE_TPM: true/false für TPM-Entsperrung
# - FSFLAGS: Btrfs-Optionen

# ============================================================================
# UUID-GENERIERUNG
# ============================================================================
# Jede Partition braucht eine eindeutige ID (UUID).
# Diese IDs werden in Dateien gespeichert, damit sie bei Wiederholung
# gleich bleiben.
# ============================================================================

generate_partition_uuids() {
    notify "Generiere Partitions-UUIDs..."

    # LUKS-Schlüssel erstellen (für Verschlüsselung)
    if [ ! -f luks.key ]; then
        dd if=/dev/random of=luks.key bs=512 count=1 2>/dev/null
        chmod 600 luks.key
    fi

    # EFI-Partition UUID
    if [ ! -f efi-part.uuid ]; then
        uuidgen > efi-part.uuid
    fi

    # Root-Partition UUID
    if [ ! -f main-part.uuid ]; then
        uuidgen > main-part.uuid
    fi

    # UUIDs in Variablen laden
    efi_part_uuid=$(cat efi-part.uuid)
    main_part_uuid=$(cat main-part.uuid)

    # Gerätepfade setzen
    efi_partition=/dev/disk/by-partuuid/${efi_part_uuid}
    main_partition=/dev/disk/by-partuuid/${main_part_uuid}

    success "UUIDs generiert: EFI=${efi_part_uuid:0:8}..., Root=${main_part_uuid:0:8}..."
}

# ============================================================================
# REPART-KONFIGURATION ERSTELLEN
# ============================================================================
# systemd-repart verwendet .conf-Dateien um Partitionen zu beschreiben.
# Wir erstellen diese Dateien im repart.d/ Verzeichnis.
# ============================================================================

create_repart_config() {
    notify "Erstelle Partitionskonfiguration..."

    rm -rf repart.d
    mkdir -p repart.d

    # ========================================================================
    # EFI-PARTITION (ESP - EFI System Partition)
    # ========================================================================
    # Größe: 1024 MB (genug für mehrere Kernel)
    # Format: FAT32 (vfat) - vom UEFI-Standard gefordert
    # ========================================================================
    cat <<EOF > repart.d/01_efi.conf
[Partition]
Type=esp
UUID=${efi_part_uuid}
SizeMinBytes=1024M
SizeMaxBytes=1024M
Format=vfat
EOF

    # ========================================================================
    # ROOT-PARTITION
    # ========================================================================
    # Format: Btrfs mit Subvolumes für Flexibilität
    # Verschlüsselung: Optional mit LUKS2
    # ========================================================================
    cat <<EOF > repart.d/02_root.conf
[Partition]
Type=root
Label=MCI-Coaching-OS
UUID=${main_part_uuid}
Format=btrfs
MakeDirectories=/@home
Subvolumes=/@home
EOF

    # Verschlüsselungsoption hinzufügen
    if [ "${DISABLE_LUKS}" == "true" ]; then
        echo "Encrypt=off" >> repart.d/02_root.conf
        warn "Verschlüsselung ist DEAKTIVIERT - Daten sind nicht geschützt!"
    elif [ "${ENABLE_TPM}" == "true" ]; then
        echo "Encrypt=key-file+tpm2" >> repart.d/02_root.conf
        success "Verschlüsselung mit TPM aktiviert"
    else
        echo "Encrypt=key-file" >> repart.d/02_root.conf
        success "Verschlüsselung ohne TPM aktiviert"
    fi
}

# ============================================================================
# PARTITIONIERUNG DURCHFÜHREN
# ============================================================================
# WARNUNG: Diese Funktion LÖSCHT alle Daten auf der Festplatte!
# ============================================================================

run_partitioning() {
    notify "Partitioniere ${DISK}..."

    # Festplatte vorher löschen (nur einmal)
    if [ ! -f disk_wiped.txt ]; then
        warn "Lösche alle Partitionen auf ${DISK}..."
        wipefs --all ${DISK}
        touch disk_wiped.txt
    fi

    # systemd-repart ausführen
    # --sector-size=512: Workaround für Bug in systemd < 258
    # --tpm2-pcrs=: PCRs nicht binden (erlaubt MOK-Änderungen)
    systemd-repart \
        --sector-size=512 \
        --empty=allow \
        --no-pager \
        --definitions=repart.d \
        --dry-run=no \
        --key-file=luks.key \
        --tpm2-device=auto \
        --tpm2-pcrs= \
        --tpm2-pcrlock= \
        ${DISK}

    success "Partitionierung abgeschlossen"
}

# ============================================================================
# AUF GERÄTE WARTEN
# ============================================================================
# Nach der Partitionierung dauert es einen Moment, bis die Geräte
# im System erscheinen. Diese Funktion wartet darauf.
# ============================================================================

wait_for_partitions() {
    notify "Warte auf Partitionen..."

    local timeout=30
    local count=0

    while [ ! -e ${main_partition} ] && [ $count -lt $timeout ]; do
        echo "Warte auf ${main_partition}..."
        sleep 1
        count=$((count + 1))
    done

    if [ ! -e ${main_partition} ]; then
        error "Timeout: Partition ${main_partition} nicht gefunden!"
        return 1
    fi

    success "Partitionen verfügbar"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

partition_disk() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 1: FESTPLATTE PARTITIONIEREN                ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    # Erklärung für Anfänger anzeigen
    if declare -f show_student_box &>/dev/null; then
        show_student_box "Was ist Partitionieren?" \
"Eine Festplatte ist wie ein großes Regal. Partitionieren bedeutet,
Trennwände einzuziehen, um verschiedene Bereiche zu schaffen:

  ┌─────────────────────────────────────────────────────────────┐
  │                    Festplatte (z.B. 500 GB)                  │
  ├─────────────┬───────────────────────────────────────────────┤
  │ EFI (1 GB)  │           Root-Partition (Rest)               │
  │ Boot-Loader │  Linux-System, Programme, Daten               │
  └─────────────┴───────────────────────────────────────────────┘

Wir erstellen zwei Partitionen:
  1. EFI-Partition: Startet das Betriebssystem (1 GB)
  2. Root-Partition: Enthält Linux und alle Dateien (Rest)"
    fi

    # Bestätigung vor kritischem Schritt
    if declare -f confirm_step &>/dev/null; then
        if ! confirm_step "Festplatte ${DISK} partitionieren" \
            "ALLE DATEN auf ${DISK} werden UNWIDERRUFLICH GELÖSCHT!" \
            "Die Partitionierung löscht die Partitionstabelle und erstellt neue Partitionen. Dies kann nicht rückgängig gemacht werden."; then
            error "Partitionierung abgebrochen durch Benutzer"
            return 1
        fi
    fi

    generate_partition_uuids
    create_repart_config
    run_partitioning
    wait_for_partitions

    # Variablen für nachfolgende Module exportieren
    export efi_partition
    export main_partition
    export efi_part_uuid
    export main_part_uuid
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    partition_disk
fi
