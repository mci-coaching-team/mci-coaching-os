#!/bin/bash
# shellcheck disable=SC2034  # Variablen werden in anderen Modulen verwendet

# ============================================================================
# MCI COACHING OS - Image Builder: Konfiguration
# ============================================================================
# Dieses Modul enthält alle Konfigurationsvariablen für den Image Builder.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist der Image Builder?
# ============================================================================
# Der Image Builder erstellt ein bootfähiges "Installations-Image".
# Dieses Image kann auf USB-Sticks geschrieben werden, um MCI Coaching OS
# auf anderen Computern zu installieren.
#
# ┌─────────────────────────────────────────────────────────────┐
# │                    IMAGE BUILDER PROZESS                    │
# ├─────────────────────────────────────────────────────────────┤
# │  1. Datenträger    →  Partitionen erstellen                 │
# │  2. Debootstrap    →  Minimales Debian installieren         │
# │  3. Pakete         →  KDE Plasma + Software hinzufügen      │
# │  4. Installer      →  Frontend + Backend kompilieren        │
# │  5. Finalisierung  →  Bootfähig machen                      │
# └─────────────────────────────────────────────────────────────┘
# ============================================================================

# ============================================================================
# STANDARD-KONFIGURATION
# ============================================================================

# Zielgerät für das Image
: "${DISK:=/dev/vdb}"

# Benutzername für das Live-System
: "${USERNAME:=live}"

# Debian-Version (Testing = Rolling Release für aktuellste Software)
# Testing enthält immer das neueste KDE Plasma 6
: "${DEBIAN_VERSION:=testing}"

# Dateisystem-Optionen: Hohe Komprimierung für kleinere Images
: "${FSFLAGS:=compress=zstd:15}"

# Cache-Verzeichnis für Bootstrap-Image
: "${BOOTSTRAP_IMAGE:=/var/cache/mci-coaching-os/bootstrap.btrfs}"

# ============================================================================
# PFADE
# ============================================================================

target=/target
SCRIPT_DIR=${SCRIPT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}
IMAGE_BUILDER_DIR="${SCRIPT_DIR}/scripts/image-builder"
MODULES_DIR="${IMAGE_BUILDER_DIR}/modules"
LIB_DIR="${SCRIPT_DIR}/scripts/lib"
INSTALLER_FILES="${SCRIPT_DIR}/installer-files"

# Partitions-UUIDs
efi_uuid=""
installer_image_uuid=""
efi_device=""
root_device=""
kernel_params=""

# ============================================================================
# WHIPTAIL-DIALOGE
# ============================================================================
# Whiptail ermöglicht interaktive Dialoge im Terminal.
# ============================================================================

USE_WHIPTAIL=true
if ! command -v whiptail &> /dev/null; then
    USE_WHIPTAIL=false
fi

# Zeigt einen Informations-Dialog
info_dialog() {
    local title="$1"
    local message="$2"
    if [ "$USE_WHIPTAIL" = true ]; then
        whiptail --title "$title" --msgbox "$message" 16 70
    else
        echo "=== $title ==="
        echo "$message"
        echo ""
    fi
}

# Zeigt einen Ja/Nein-Dialog
yesno_dialog() {
    local title="$1"
    local question="$2"
    if [ "$USE_WHIPTAIL" = true ]; then
        if whiptail --title "$title" --yesno "$question" 14 70; then
            return 0
        else
            return 1
        fi
    else
        echo "=== $title ==="
        echo "$question"
        read -p "[j/n]: " answer
        if [[ "$answer" =~ ^[JjYy]$ ]]; then
            return 0
        else
            return 1
        fi
    fi
}

# Zeigt einen Schritt-Dialog
step_dialog() {
    local title="$1"
    local description="$2"
    local details="$3"
    if [ "$USE_WHIPTAIL" = true ]; then
        whiptail --title "Schritt: $title" --msgbox "$description\n\n$details" 18 75
    else
        echo ""
        echo ">>> SCHRITT: $title"
        echo "$description"
        echo "$details"
        echo ""
    fi
}

# Interaktive Eingabeaufforderung
notify() {
    echo -en "\033[32m$*\033[0m> "
    read -r
}

# Fehlerausgabe
error() {
    echo -e "\033[31mFEHLER: $*\033[0m" >&2
}

# Warnungsausgabe
warn() {
    echo -e "\033[33mWARNUNG: $*\033[0m" >&2
}

# Erfolgsausgabe
success() {
    echo -e "\033[32m✓ $*\033[0m"
}

# Info-Ausgabe
info() {
    echo -e "\033[34mℹ $*\033[0m"
}

# ============================================================================
# UUID-MANAGEMENT
# ============================================================================

load_or_generate_uuids() {
    # EFI-Partition UUID
    if [ ! -f efi-part.uuid ]; then
        uuidgen > efi-part.uuid
    fi
    efi_uuid=$(cat efi-part.uuid)

    # Installer-Image UUID
    if [ ! -f installer-image-part.uuid ]; then
        uuidgen > installer-image-part.uuid
    fi
    installer_image_uuid=$(cat installer-image-part.uuid)

    # Gerätepfade setzen
    efi_device="/dev/disk/by-partuuid/${efi_uuid}"
    root_device="/dev/disk/by-partuuid/${installer_image_uuid}"
    kernel_params="rw quiet root=${root_device} rootfstype=btrfs rootflags=subvol=@ splash"
}

# ============================================================================
# HILFSFUNKTIONEN
# ============================================================================

# Kopiert eine Datei aus installer-files
install_file() {
    local file="$1"
    echo "Kopiere $file nach ${target}"
    rm -rf "${target:?}/$file"
    cp -r "${INSTALLER_FILES}/$file" "${target}/$file"
}

# Prüft ob Root
check_root() {
    if [ "$(id -u)" -ne 0 ]; then
        error "Dieses Skript muss als root ausgeführt werden!"
        exit 1
    fi
}
