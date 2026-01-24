#!/bin/bash
# shellcheck disable=SC2154  # Variablen werden von aufrufendem Skript gesetzt

# ============================================================================
# MCI COACHING OS - Gemeinsame Partitionierungs-Bibliothek
# ============================================================================
# Diese Bibliothek enthält gemeinsam genutzte Funktionen für die
# Partitionierung, die sowohl vom Installer als auch vom Image-Builder
# verwendet werden.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Warum eine gemeinsame Bibliothek?
# ============================================================================
# Wenn mehrere Skripte die gleiche Funktionalität benötigen, ist es sinnvoll,
# diese in eine Bibliothek auszulagern. Das hat mehrere Vorteile:
#
#   1. DRY-Prinzip: "Don't Repeat Yourself" - Code nicht duplizieren
#   2. Wartbarkeit: Änderungen müssen nur an einer Stelle gemacht werden
#   3. Testbarkeit: Gemeinsame Funktionen können zentral getestet werden
#   4. Konsistenz: Alle Skripte verhalten sich gleich
#
# Diese Bibliothek wird mit "source scripts/lib/partitioning.sh" eingebunden.
# ============================================================================

# ============================================================================
# GERÄTE-VALIDIERUNG
# ============================================================================

# Prüft ob ein Geräte-Pfad gültig ist
# Argumente: $1 = Gerätepfad (z.B. /dev/sda)
# Rückgabe: 0 bei Erfolg, 1 bei Fehler
validate_block_device() {
    local device="$1"

    if [ -z "$device" ]; then
        error "Kein Gerät angegeben!"
        return 1
    fi

    if [ ! -b "$device" ]; then
        error "Gerät ${device} existiert nicht oder ist kein Block-Device!"
        error "Verfügbare Block-Devices:"
        lsblk -d -o NAME,SIZE,TYPE,MODEL 2>/dev/null | head -20 || true
        return 1
    fi

    return 0
}

# Prüft ob ein Gerät gemountet ist
# Argumente: $1 = Gerätepfad
# Rückgabe: 0 wenn gemountet, 1 wenn nicht gemountet
is_device_mounted() {
    local device="$1"

    if grep -qs "$device" /proc/mounts; then
        return 0
    fi

    # Auch Partitionen prüfen (z.B. /dev/sda1, /dev/sda2)
    if grep -qs "${device}[0-9]" /proc/mounts; then
        return 0
    fi

    # NVMe-Partitionen (z.B. /dev/nvme0n1p1)
    if grep -qs "${device}p[0-9]" /proc/mounts; then
        return 0
    fi

    return 1
}

# Prüft ob ein Gerät für Partitionierung bereit ist
# Argumente: $1 = Gerätepfad
# Rückgabe: 0 wenn bereit, 1 bei Problemen
check_device_ready() {
    local device="$1"

    if ! validate_block_device "$device"; then
        return 1
    fi

    if is_device_mounted "$device"; then
        error "Gerät ${device} ist noch gemountet!"
        error "Gemountete Partitionen:"
        grep "$device" /proc/mounts 2>/dev/null || true
        error ""
        error "Bitte erst alle Partitionen unmounten:"
        error "  umount ${device}*"
        return 1
    fi

    return 0
}

# ============================================================================
# DISK-LÖSCHUNG
# ============================================================================

# Löscht alle Partitionsinformationen von einem Gerät
# Argumente: $1 = Gerätepfad, $2 = Marker-Datei (optional)
# Rückgabe: 0 bei Erfolg, 1 bei Fehler
wipe_disk() {
    local device="$1"
    local marker="${2:-disk_wiped.txt}"

    # Nur einmal löschen (Idempotenz)
    if [ -f "$marker" ]; then
        notify "Disk wurde bereits gelöscht (Marker: $marker)"
        return 0
    fi

    warn "Lösche alle Partitionen auf ${device}..."

    if ! wipefs --all "$device" 2>&1; then
        error "Konnte Partitionstabelle auf ${device} nicht löschen!"
        error "Möglicherweise fehlen Root-Rechte oder das Gerät ist in Benutzung."
        return 1
    fi

    # Kurze Wartezeit für Kernel-Updates
    sync
    sleep 1

    # Marker erstellen
    touch "$marker"

    success "Alle Partitionen auf ${device} gelöscht"
    return 0
}

# ============================================================================
# UUID-GENERIERUNG UND VALIDIERUNG
# ============================================================================

# Generiert eine neue UUID und speichert sie in einer Datei
# Argumente: $1 = Dateiname für UUID
# Rückgabe: 0 bei Erfolg, UUID in stdout
generate_uuid() {
    local uuid_file="$1"

    # Nur generieren wenn Datei nicht existiert
    if [ -f "$uuid_file" ]; then
        cat "$uuid_file"
        return 0
    fi

    local new_uuid
    new_uuid=$(uuidgen) || {
        error "Konnte UUID nicht generieren!"
        return 1
    }

    echo "$new_uuid" > "$uuid_file" || {
        error "Konnte UUID nicht in ${uuid_file} speichern!"
        return 1
    }

    echo "$new_uuid"
}

# Validiert ob ein String eine gültige UUID ist
# Argumente: $1 = UUID-String
# Rückgabe: 0 wenn gültig, 1 wenn ungültig
validate_uuid() {
    local uuid="$1"

    # UUID-Format: 8-4-4-4-12 Hex-Zeichen
    if [[ "$uuid" =~ ^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ ]]; then
        return 0
    fi

    error "Ungültiges UUID-Format: $uuid"
    return 1
}

# ============================================================================
# LUKS-SCHLÜSSEL
# ============================================================================

# Generiert einen LUKS-Schlüssel
# Argumente: $1 = Dateiname für Schlüssel (default: luks.key)
# Rückgabe: 0 bei Erfolg
generate_luks_key() {
    local key_file="${1:-luks.key}"

    if [ -f "$key_file" ]; then
        notify "LUKS-Schlüssel existiert bereits: $key_file"
        return 0
    fi

    if ! dd if=/dev/random of="$key_file" bs=512 count=1 2>/dev/null; then
        error "Konnte LUKS-Schlüssel nicht erstellen!"
        return 1
    fi

    chmod 600 "$key_file" || {
        error "Konnte Berechtigungen für $key_file nicht setzen!"
        rm -f "$key_file"
        return 1
    }

    success "LUKS-Schlüssel erstellt: $key_file"
    return 0
}

# ============================================================================
# SYSTEMD-REPART WRAPPER
# ============================================================================

# Führt systemd-repart aus mit Standard-Optionen
# Argumente:
#   $1 = Gerätepfad
#   $2 = Definitions-Verzeichnis (default: repart.d)
#   $3... = Zusätzliche Optionen
# Rückgabe: 0 bei Erfolg
run_systemd_repart() {
    local device="$1"
    local definitions="${2:-repart.d}"
    shift 2
    local extra_opts=("$@")

    if [ ! -d "$definitions" ]; then
        error "Definitions-Verzeichnis ${definitions} existiert nicht!"
        return 1
    fi

    notify "Führe systemd-repart auf ${device} aus..."

    # Standard-Optionen:
    # --sector-size=512: Workaround für Bug in systemd < 258
    # --empty=allow: Erlaubt leere/neue Disks
    # --no-pager: Keine interaktive Ausgabe
    # --dry-run=no: Wirklich ausführen
    if ! systemd-repart \
        --sector-size=512 \
        --empty=allow \
        --no-pager \
        --definitions="$definitions" \
        --dry-run=no \
        "${extra_opts[@]}" \
        "$device"; then
        error "systemd-repart fehlgeschlagen auf ${device}!"
        return 1
    fi

    success "Partitionierung auf ${device} abgeschlossen"
    return 0
}

# ============================================================================
# PARTITION WARTEN
# ============================================================================

# Wartet bis eine Partition im System erscheint
# Argumente: $1 = Partition-Pfad, $2 = Timeout in Sekunden (default: 30)
# Rückgabe: 0 wenn gefunden, 1 bei Timeout
wait_for_partition() {
    local partition="$1"
    local timeout="${2:-30}"
    local count=0

    while [ ! -e "$partition" ] && [ "$count" -lt "$timeout" ]; do
        echo "Warte auf ${partition}... (${count}/${timeout}s)"
        sleep 1
        count=$((count + 1))
    done

    if [ ! -e "$partition" ]; then
        error "Timeout: Partition ${partition} nicht gefunden nach ${timeout}s!"
        return 1
    fi

    success "Partition ${partition} verfügbar"
    return 0
}

# ============================================================================
# HILFSFUNKTIONEN
# ============================================================================

# Zeigt Partitions-Layout einer Disk an
# Argumente: $1 = Gerätepfad
show_disk_layout() {
    local device="$1"

    echo ""
    echo "Partitions-Layout von ${device}:"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT "$device" 2>/dev/null || true
    echo ""
}

# Prüft ob genug Speicherplatz auf einem Gerät ist
# Argumente: $1 = Gerätepfad, $2 = Mindestgröße in GB
# Rückgabe: 0 wenn genug, 1 wenn nicht
check_disk_size() {
    local device="$1"
    local min_size_gb="$2"

    local size_bytes
    size_bytes=$(lsblk -bno SIZE "$device" 2>/dev/null | head -1)

    if [ -z "$size_bytes" ]; then
        error "Konnte Größe von ${device} nicht ermitteln!"
        return 1
    fi

    local size_gb=$((size_bytes / 1024 / 1024 / 1024))

    if [ "$size_gb" -lt "$min_size_gb" ]; then
        error "Gerät ${device} ist zu klein: ${size_gb}GB (mindestens ${min_size_gb}GB benötigt)"
        return 1
    fi

    success "Gerät ${device} hat ${size_gb}GB (mindestens ${min_size_gb}GB benötigt)"
    return 0
}
