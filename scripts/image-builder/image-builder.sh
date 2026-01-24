#!/bin/bash

# ============================================================================
# MCI COACHING OS - Image Builder (Orchestrierung)
# ============================================================================
# Dieses Skript erstellt ein bootfähiges MCI Coaching OS Installer-Image.
# Es lädt und führt alle Module in der richtigen Reihenfolge aus.
#
# Version: 0.9 BETA
# Datum: 23.01.2026
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# VERWENDUNG
# ============================================================================
#   sudo ./image-builder.sh              # Erstellt das Image
#   sudo DISK=/dev/sdX ./image-builder.sh # Mit anderem Zielgerät
#
# ============================================================================
# FÜR SCHÜLER: Was ist ein Image?
# ============================================================================
# Ein "Image" ist wie ein Foto einer kompletten Festplatte. Es enthält:
# - Das Betriebssystem (Debian + KDE Plasma)
# - Den MCI Coaching OS Installer
# - Alle Lernmaterialien
#
# Dieses Image kann auf USB-Sticks kopiert werden, um andere Computer
# zu installieren - wie eine "Installations-CD" in Datei-Form.
#
# ┌─────────────────────────────────────────────────────────────┐
# │                    IMAGE BUILDER PROZESS                    │
# └───────────────────────────┬─────────────────────────────────┘
#                             │
#     ┌───────────────────────┼───────────────────────┐
#     ▼                       ▼                       ▼
# ┌──────────┐         ┌──────────┐         ┌──────────┐
# │ Voraus-  │    →    │ Partitio-│    →    │ Deboo-   │  →  ...
# │ setzungen│         │ nieren   │         │ tstrap   │
# └──────────┘         └──────────┘         └──────────┘
# ============================================================================

set -euo pipefail

# ============================================================================
# PFADE ERMITTELN
# ============================================================================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SCRIPT_DIR="${SCRIPT_DIR}/../.."
MODULES_DIR="${SCRIPT_DIR}/scripts/image-builder/modules"
LIB_DIR="${SCRIPT_DIR}/scripts/lib"

# ============================================================================
# GEMEINSAME BIBLIOTHEK LADEN
# ============================================================================
if [ -f "${LIB_DIR}/common.sh" ]; then
    source "${LIB_DIR}/common.sh"
else
    echo "FEHLER: Bibliothek ${LIB_DIR}/common.sh nicht gefunden!"
    exit 1
fi

# ============================================================================
# KONFIGURATION LADEN
# ============================================================================
if [ -f "${MODULES_DIR}/00_config.sh" ]; then
    source "${MODULES_DIR}/00_config.sh"
else
    echo "FEHLER: Konfiguration ${MODULES_DIR}/00_config.sh nicht gefunden!"
    exit 1
fi

# ============================================================================
# INSTALLATIONS-SCHRITTE DEFINIEREN
# ============================================================================
# Diese Liste definiert welche Module in welcher Reihenfolge ausgeführt werden.
# Jeder Eintrag hat das Format: "modul_name:funktion:beschreibung"
# ============================================================================

BUILD_STEPS=(
    "01_prerequisites:check_prerequisites:Voraussetzungen prüfen"
    "02_partition:partition_disk:Datenträger partitionieren"
    "03_bootstrap:run_bootstrap:Basissystem installieren"
    "04_sources:setup_sources:Paketquellen konfigurieren"
    "05_packages:install_packages:Pakete installieren"
    "06_snapshot:create_base_snapshot:Snapshot erstellen"
    "07_users:setup_users:Benutzer einrichten"
    "08_bootloader:setup_bootloader:Bootloader konfigurieren"
    "09_installer:install_installer:Installer installieren"
    "10_cleanup:run_cleanup:Aufräumen und finalisieren"
)

# ============================================================================
# MODUL AUSFÜHREN
# ============================================================================
run_module() {
    local module_name="$1"
    local function_name="$2"
    local description="$3"
    local step_number="$4"
    local total_steps="$5"

    echo ""
    info "[$step_number/$total_steps] $description"

    # Modul laden
    local module_file="${MODULES_DIR}/${module_name}.sh"
    if [ ! -f "$module_file" ]; then
        error "Modul nicht gefunden: $module_file"
        return 1
    fi

    # shellcheck source=/dev/null  # Module werden dynamisch geladen
    source "$module_file"

    # Funktion ausführen
    if declare -f "$function_name" > /dev/null; then
        $function_name
        local result=$?
        if [ $result -eq 0 ]; then
            success "$description - FERTIG"
        else
            error "$description - FEHLGESCHLAGEN (Code: $result)"
            return $result
        fi
    else
        error "Funktion '$function_name' nicht gefunden in $module_name"
        return 1
    fi
}

# ============================================================================
# HAUPT-BUILD-PROZESS
# ============================================================================
main() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║       MCI COACHING OS - IMAGE BUILDER                          ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    # Build durchführen
    local total_steps=${#BUILD_STEPS[@]}
    local current_step=0

    for step in "${BUILD_STEPS[@]}"; do
        current_step=$((current_step + 1))

        # Schritt parsen (Format: "modul:funktion:beschreibung")
        IFS=':' read -r module_name function_name description <<< "$step"

        # Modul ausführen
        if ! run_module "$module_name" "$function_name" "$description" "$current_step" "$total_steps"; then
            error "Build bei Schritt $current_step abgebrochen!"
            exit 10
        fi
    done
}

# ============================================================================
# SKRIPT STARTEN
# ============================================================================

# Nur ausführen wenn direkt aufgerufen (nicht wenn per source geladen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
