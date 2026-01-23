#!/bin/bash

# ============================================================================
# MCI COACHING OS - Haupt-Installer (Orchestrierung)
# ============================================================================
# Dieses Skript orchestriert die Installation von MCI Coaching OS.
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
#   sudo ./installer.sh                    # Interaktive Installation
#   sudo NON_INTERACTIVE=1 ./installer.sh  # Automatische Installation
#
# ============================================================================
# FÜR SCHÜLER: Was ist Orchestrierung?
# ============================================================================
# Orchestrierung bedeutet, viele kleine Aufgaben in der richtigen
# Reihenfolge zu koordinieren - wie ein Dirigent ein Orchester leitet.
#
# Dieses Skript ist der "Dirigent" und die Module sind die "Musiker":
#
#   ┌─────────────────────────────────────────────────────────────┐
#   │                    INSTALLER (Orchestrierung)                │
#   └───────────────────────────┬─────────────────────────────────┘
#                               │
#         ┌─────────────────────┼─────────────────────┐
#         ▼                     ▼                     ▼
#   ┌───────────┐        ┌───────────┐        ┌───────────┐
#   │ 01_parti- │   →    │ 02_encryp-│   →    │ 03_file-  │  →  ...
#   │   tion    │        │   tion    │        │  system   │
#   └───────────┘        └───────────┘        └───────────┘
#
# Vorteile dieser Struktur:
# - Jedes Modul hat eine klare Aufgabe (max. 250 Zeilen)
# - Module können einzeln getestet werden
# - Einfacher zu verstehen und zu warten
# ============================================================================

set -eo pipefail

# ============================================================================
# PFADE ERMITTELN
# ============================================================================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"
MODULES_DIR="${SCRIPT_DIR}/modules"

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
    error "Konfiguration ${MODULES_DIR}/00_config.sh nicht gefunden!"
    exit 1
fi

# ============================================================================
# INSTALLATIONS-SCHRITTE DEFINIEREN
# ============================================================================
# Diese Liste definiert welche Module in welcher Reihenfolge ausgeführt werden.
# Jeder Eintrag hat das Format: "modul_name:funktion:beschreibung"
# ============================================================================

INSTALL_STEPS=(
    "01_partition:partition_disk:Festplatte partitionieren"
    "02_encryption:setup_encryption:Verschlüsselung einrichten"
    "03_filesystem:setup_filesystem:Dateisystem vorbereiten"
    "04_bootstrap:run_bootstrap:Basissystem installieren"
    "05_sources:setup_sources:Paketquellen konfigurieren"
    "06_packages:install_packages:Basis-Pakete installieren"
    "07_bootloader:setup_bootloader:Bootloader einrichten"
    "08_users:setup_users:Benutzer einrichten"
    "09_desktop:install_desktop:Desktop installieren"
    "10_education:install_education:Bildungspakete installieren"
    "11_security:setup_security:Sicherheit konfigurieren"
    "12_cleanup:run_cleanup:Aufräumen und fertigstellen"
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
    log "Starte Modul: $module_name ($function_name)"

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
            log "Modul $module_name erfolgreich"
        else
            error "$description - FEHLGESCHLAGEN (Code: $result)"
            log "Modul $module_name fehlgeschlagen: $result"
            return $result
        fi
    else
        error "Funktion '$function_name' nicht gefunden in $module_name"
        return 1
    fi
}

# ============================================================================
# VORAUSSETZUNGEN PRÜFEN
# ============================================================================
check_prerequisites() {
    info "Prüfe Voraussetzungen..."

    # Root-Rechte
    check_root

    # Wichtige Befehle
    local required_commands=(
        "cryptsetup"
        "debootstrap"
        "btrfs"
        "systemd-repart"
        "uuidgen"
    )

    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" &> /dev/null; then
            warn "Befehl '$cmd' nicht gefunden - installiere..."
            apt update -y && apt install -y cryptsetup debootstrap btrfs-progs \
                systemd-repart uuid-runtime mokutil tpm2-tools pv
            break
        fi
    done

    # Konfiguration validieren
    if ! validate_config; then
        error "Konfiguration ungültig!"
        exit 2
    fi

    success "Voraussetzungen erfüllt"
}

# ============================================================================
# HAUPT-INSTALLATION
# ============================================================================
main() {
    # Log initialisieren
    init_log
    log "Installation gestartet"

    # Banner anzeigen
    if [ -z "${NON_INTERACTIVE}" ]; then
        show_banner
        echo -e "${COLOR_YELLOW}⚠  WARNUNG: Die gesamte Festplatte ${DISK} wird überschrieben!${COLOR_RESET}"
        echo ""
        echo -e "${COLOR_GREEN}Drücke Enter bei grünen Eingabeaufforderungen${COLOR_RESET}"
        echo ""
    fi

    # Voraussetzungen prüfen
    check_prerequisites

    # Installation durchführen
    local total_steps=${#INSTALL_STEPS[@]}
    local current_step=0

    for step in "${INSTALL_STEPS[@]}"; do
        current_step=$((current_step + 1))

        # Schritt parsen (Format: "modul:funktion:beschreibung")
        IFS=':' read -r module_name function_name description <<< "$step"

        # Modul ausführen
        if ! run_module "$module_name" "$function_name" "$description" "$current_step" "$total_steps"; then
            error "Installation bei Schritt $current_step abgebrochen!"
            log "Installation abgebrochen bei: $module_name"
            exit 10
        fi
    done

    # Erfolg!
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║              INSTALLATION ERFOLGREICH!                         ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    success "MCI Coaching OS wurde erfolgreich installiert!"
    echo ""
    info "Nächste Schritte:"
    echo "  1. Computer neu starten"
    echo "  2. Von der internen Festplatte booten"
    echo "  3. Mit Benutzername '${USERNAME}' anmelden"
    echo ""

    log "Installation erfolgreich abgeschlossen"
}

# ============================================================================
# SKRIPT STARTEN
# ============================================================================

# Nur ausführen wenn direkt aufgerufen (nicht wenn per source geladen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
