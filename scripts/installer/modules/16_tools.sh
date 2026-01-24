#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: MCI-Tools Installation
# ============================================================================
# Dieses Modul installiert die MCI Coaching OS Verwaltungs-Tools:
# - mci-about: Systeminformationen
# - mci-health-check: System-Diagnose
# - mci-update: Intelligentes Update-Tool
# - mci-cleanup: System-Bereinigung
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FUER SCHUELER: Was sind die MCI-Tools?
# ============================================================================
# Die MCI-Tools sind spezielle Programme, die dir helfen, deinen Computer
# zu verwalten:
#
# ┌─────────────────────────────────────────────────────────────┐
# │  Tool              │  Funktion                              │
# ├────────────────────┼────────────────────────────────────────┤
# │  mci-about         │  Zeigt System-Informationen            │
# │  mci-health-check  │  Prueft ob alles funktioniert          │
# │  mci-update        │  Haelt das System aktuell              │
# │  mci-cleanup       │  Rauemt auf und gibt Speicher frei     │
# └────────────────────┴────────────────────────────────────────┘
#
# Du findest diese Tools im Anwendungsmenue unter "System".
# Oder fuehre sie im Terminal aus: mci-about, mci-health-check, etc.
# ============================================================================

# Dieses Modul benoetigt folgende Variablen:
# - target: Mount-Punkt fuer das neue System
# - ENABLE_MCI_TOOLS: true/false (Standard: true)

# ============================================================================
# MCI-TOOLS INSTALLIEREN
# ============================================================================

install_mci_tools() {
    if [ "${ENABLE_MCI_TOOLS:-true}" != "true" ]; then
        return 0
    fi

    notify "Installiere MCI-Tools..."

    # Zielverzeichnisse erstellen
    mkdir -p "${target}/usr/local/bin"
    mkdir -p "${target}/usr/share/applications"
    mkdir -p "${target}/etc/mci-coaching-os"

    # Tools-Liste
    local tools=("mci-about" "mci-cleanup" "mci-health-check" "mci-update" "mci-zram-setup")

    # Tools installieren
    for tool in "${tools[@]}"; do
        local src="/usr/share/mci-coaching-os/tools/${tool}"
        local dest="${target}/usr/local/bin/${tool}"

        if [ -f "$src" ]; then
            cp "$src" "$dest"
            chmod +x "$dest"
            log "Tool installiert: $tool"
        elif [ -f "${target}/usr/local/bin/${tool}" ]; then
            # Bereits vorhanden (aus installer-files)
            chmod +x "${target}/usr/local/bin/${tool}"
            log "Tool bereits vorhanden: $tool"
        else
            warn "Tool nicht gefunden: $tool"
        fi
    done

    success "MCI-Tools installiert"
}

# ============================================================================
# DESKTOP-EINTRAEGE INSTALLIEREN
# ============================================================================

install_desktop_entries() {
    if [ "${ENABLE_MCI_TOOLS:-true}" != "true" ]; then
        return 0
    fi

    notify "Installiere Desktop-Eintraege..."

    # Desktop-Eintraege Liste
    local entries=(
        "mci-about.desktop"
        "mci-cleanup.desktop"
        "mci-health-check.desktop"
        "mci-update.desktop"
    )

    # Desktop-Eintraege kopieren
    for entry in "${entries[@]}"; do
        local src="/usr/share/mci-coaching-os/applications/${entry}"
        local dest="${target}/usr/share/applications/${entry}"

        if [ -f "$src" ]; then
            cp "$src" "$dest"
            log "Desktop-Eintrag installiert: $entry"
        elif [ -f "${target}/usr/share/applications/${entry}" ]; then
            # Bereits vorhanden (aus installer-files)
            log "Desktop-Eintrag bereits vorhanden: $entry"
        else
            warn "Desktop-Eintrag nicht gefunden: $entry"
        fi
    done

    success "Desktop-Eintraege installiert"
}

# ============================================================================
# VERSIONSINFORMATIONEN ERSTELLEN
# ============================================================================

create_version_info() {
    notify "Erstelle Versionsinformationen..."

    # Versionsverzeichnis
    mkdir -p "${target}/etc/mci-coaching-os"

    # Versionsdatei
    echo "1.0.0" > "${target}/etc/mci-coaching-os/version"

    # Edition
    echo "Education" > "${target}/etc/mci-coaching-os/edition"

    # Build-Informationen
    cat > "${target}/etc/mci-coaching-os/build-info" <<EOF
# MCI Coaching OS Build-Informationen
BUILD_DATE=$(date -Iseconds)
BUILD_HOST=$(hostname)
INSTALLER_VERSION=1.0.0
DEBIAN_VERSION=${DEBIAN_VERSION:-testing}
EOF

    success "Versionsinformationen erstellt"
}

# ============================================================================
# DOKUMENTATIONSVERZEICHNIS ERSTELLEN
# ============================================================================

create_doc_directory() {
    notify "Erstelle Dokumentationsverzeichnis..."

    mkdir -p "${target}/usr/share/doc/mci-coaching-os"

    # README erstellen
    cat > "${target}/usr/share/doc/mci-coaching-os/README" <<'EOF'
MCI Coaching OS
===============

Ein Linux-Betriebssystem fuer den Bildungsbereich.

Lerneinheiten: /usr/share/mci-coaching-os/lerneinheiten/
Dokumentation: /usr/share/doc/mci-coaching-os/

MCI-Tools:
- mci-about        : Systeminformationen anzeigen
- mci-health-check : System-Diagnose durchfuehren
- mci-update       : System aktualisieren
- mci-cleanup      : System bereinigen

Hilfe:
- GitHub: https://github.com/mci-coaching-team/mci-coaching-os
- Dokumentation: /usr/share/doc/mci-coaching-os/

Copyright (C) 2026 Meik Cierpka
Lizenz: GNU General Public License v3
EOF

    success "Dokumentationsverzeichnis erstellt"
}

# ============================================================================
# BENUTZER-VERZEICHNISSE VORBEREITEN
# ============================================================================

prepare_user_directories() {
    notify "Bereite Benutzer-Verzeichnisse vor..."

    # Skeleton-Verzeichnis fuer neue Benutzer
    mkdir -p "${target}/etc/skel/.local/share/mci-coaching"
    mkdir -p "${target}/etc/skel/.local/share/mci-coaching/logs"
    mkdir -p "${target}/etc/skel/.config/mci-coaching"

    # Standard-Konfiguration
    cat > "${target}/etc/skel/.config/mci-coaching/settings.conf" <<'EOF'
# MCI Coaching OS - Benutzereinstellungen
# Diese Datei wird von den MCI-Tools verwendet.

[General]
# Ausfuehrliche Ausgabe (true/false)
verbose=false

# Automatische Updates pruefen (true/false)
check_updates=true

[Cleanup]
# Tage bis Dateien im Cache geloescht werden
cache_max_age=7

# Tage bis Journal-Logs geloescht werden
journal_max_age=7

[Update]
# Flatpak-Updates einschliessen (true/false)
include_flatpak=true

# Firmware-Updates einschliessen (true/false)
include_firmware=false
EOF

    success "Benutzer-Verzeichnisse vorbereitet"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_tools_info() {
    echo ""
    echo "=========================================================================="
    echo "                    MCI-TOOLS INSTALLIERT"
    echo "=========================================================================="
    echo ""
    echo "Installierte Verwaltungs-Tools:"
    echo ""
    echo "  mci-about"
    echo "    Zeigt Informationen ueber MCI Coaching OS"
    echo "    Verwendung: mci-about oder mci-about --cli"
    echo ""
    echo "  mci-health-check"
    echo "    Fuehrt eine System-Diagnose durch"
    echo "    Verwendung: mci-health-check oder mci-health-check --quick"
    echo ""
    echo "  mci-update"
    echo "    Aktualisiert System-Pakete und Anwendungen"
    echo "    Verwendung: mci-update oder mci-update --all"
    echo ""
    echo "  mci-cleanup"
    echo "    Bereinigt das System und gibt Speicherplatz frei"
    echo "    Verwendung: mci-cleanup oder mci-cleanup --all"
    echo ""
    echo "Diese Tools findest du auch im Anwendungsmenue unter 'System'."
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_tools() {
    echo ""
    echo "=========================================================================="
    echo "            SCHRITT 16: MCI-TOOLS INSTALLIEREN"
    echo "=========================================================================="
    echo ""

    install_mci_tools
    install_desktop_entries
    create_version_info
    create_doc_directory
    prepare_user_directories
    show_tools_info

    log "Tools-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgefuehrt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_tools
fi
