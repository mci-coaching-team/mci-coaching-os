#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Bildungspakete und Lerneinheiten
# ============================================================================
# Dieses Modul installiert Software und Materialien für den Informatik-
# unterricht. Es enthält Programmiersprachen, Datenbank-Tools und mehr.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist in diesem Modul?
# ============================================================================
# Dieses Modul installiert alles, was du zum Programmieren-Lernen brauchst:
#
# ┌─────────────────────────────────────────────────────────────┐
# │                    INSTALLIERTE SOFTWARE                    │
# ├─────────────────────────────────────────────────────────────┤
# │  Programmierung  │  Python, IDLE (apt)                     │
# │  Datenbanken     │  SQLite (apt), DB Browser (Flatpak)     │
# │  Office          │  LibreOffice (Flatpak)                  │
# │  Grafik          │  GIMP, Inkscape (Flatpak)               │
# │  Entwicklung     │  Geany (Flatpak)                        │
# │  Terminal        │  htop, tree, nano, curl, git (apt)      │
# │  Mathe/Natur     │  Kalzium (Flatpak)                      │
# └─────────────────────────────────────────────────────────────┘
#
# Flatpak-Apps werden beim ersten Boot automatisch installiert.
# Vorteile: Aktuellere Versionen, bessere Isolation, einfache Updates.
#
# Die Lerneinheiten findest du unter:
#   /usr/share/mci-coaching-os/lerneinheiten/
#
# Themen:
#   - Linux-Grundlagen
#   - Terminal-Befehle
#   - Python-Programmierung
#   - Webentwicklung (HTML, CSS, JavaScript)
#   - Datenbanken (SQL)
#   - Netzwerke
# ============================================================================

# Flatpak-Hilfsfunktionen laden
SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=../../lib/flatpak.sh
source "${SCRIPT_DIR}/../../lib/flatpak.sh" 2>/dev/null || true

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - ENABLE_LEARNING_UNITS: true/false

# ============================================================================
# BILDUNGSPAKETE INSTALLIEREN
# ============================================================================

install_education_packages() {
    if [ "${ENABLE_LEARNING_UNITS}" != "true" ]; then
        return 0
    fi

    notify "Installiere Bildungspakete (System-Pakete via apt)..."

    cat <<'EOF' > ${target}/tmp/run_education.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# ============================================================================
# PROGRAMMIERUNG (apt - benötigt System-Integration)
# ============================================================================
# Python ist die beliebteste Einsteiger-Programmiersprache

# Python und Paketmanager
apt install -y python3 python3-pip python3-venv

# IDLE: Python-IDE für Anfänger (mit dem Turtle-Modul!)
# Bleibt apt wegen Turtle-Grafik und System-Integration
apt install -y idle

# ============================================================================
# DATENBANKEN (apt - Kommandozeile)
# ============================================================================
# SQLite ist perfekt zum Lernen - keine Server-Einrichtung nötig

# SQLite Kommandozeilen-Tool (apt für Terminal-Integration)
apt install -y sqlite3

# DB Browser for SQLite → Flatpak (io.github.sqlitebrowser.sqlitebrowser)

# ============================================================================
# OFFICE & PRODUKTIVITÄT
# ============================================================================
# LibreOffice → Flatpak (org.libreoffice.LibreOffice)
# Vorteile: Aktuellste Version, bessere Schriftarten-Unterstützung

# ============================================================================
# BILDBEARBEITUNG
# ============================================================================
# GIMP → Flatpak (org.gimp.GIMP)
# Inkscape → Flatpak (org.inkscape.Inkscape)
# Vorteile: Aktuelle Plugins, neueste Features

# ============================================================================
# ENTWICKLUNG
# ============================================================================
# Geany → Flatpak (org.geany.Geany)

# ============================================================================
# MATHEMATIK & NATURWISSENSCHAFTEN
# ============================================================================
# Kalzium → Flatpak (org.kde.kalzium)

# ============================================================================
# TERMINAL-WERKZEUGE (apt - System-Integration erforderlich)
# ============================================================================
# Diese Tools helfen beim Lernen von Linux-Befehlen

# htop: Besserer Taskmanager für das Terminal
apt install -y htop

# tree: Zeigt Verzeichnisstruktur als Baum
apt install -y tree

# nano: Einfacher Text-Editor (einfacher als vim!)
apt install -y nano

# curl: HTTP-Anfragen im Terminal
apt install -y curl

# git: Versionskontrolle (wichtig für Programmierer!)
apt install -y git

# neofetch: Zeigt System-Info schön an (Motivations-Tool!)
apt install -y neofetch || true

EOF

    chroot ${target}/ bash /tmp/run_education.sh || true
    rm -f ${target}/tmp/run_education.sh

    success "System-Pakete installiert"
}

# ============================================================================
# FLATPAK-ANWENDUNGEN KONFIGURIEREN
# ============================================================================
# Diese Anwendungen werden beim ersten Boot automatisch installiert.
# Vorteile von Flatpak:
# - Immer aktuelle Versionen
# - Bessere Sandbox-Isolation
# - Einfache Updates über Discover

setup_education_flatpaks() {
    if [ "${ENABLE_LEARNING_UNITS}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere Flatpak-Anwendungen für ersten Boot..."

    # Liste der Bildungs-Flatpaks
    local flatpak_ids=(
        "org.libreoffice.LibreOffice"        # Office-Suite
        "org.gimp.GIMP"                       # Bildbearbeitung
        "org.inkscape.Inkscape"               # Vektorgrafik
        "org.geany.Geany"                     # Code-Editor
        "io.github.sqlitebrowser.sqlitebrowser"  # Datenbank-GUI
        "org.kde.kalzium"                     # Periodensystem
    )

    # First-Boot-Skript erstellen (aus lib/flatpak.sh)
    if declare -f create_flatpak_firstboot_script &>/dev/null; then
        create_flatpak_firstboot_script "$target" "${flatpak_ids[@]}"
    else
        # Fallback: Manuelles Skript erstellen
        create_education_flatpak_script "${flatpak_ids[@]}"
    fi

    success "Flatpak-Installation für ersten Boot konfiguriert"
}

# Fallback-Funktion falls lib/flatpak.sh nicht geladen wurde
create_education_flatpak_script() {
    local flatpak_ids=("$@")

    # Systemd-Service für First-Boot
    cat <<'EOF' > "${target}/etc/systemd/system/mci-flatpak-education.service"
[Unit]
Description=MCI Coaching OS - Bildungs-Flatpaks installieren
After=network-online.target
Wants=network-online.target
ConditionPathExists=!/var/lib/mci-flatpak-education-done

[Service]
Type=oneshot
ExecStart=/usr/local/bin/mci-flatpak-education.sh
ExecStartPost=/usr/bin/touch /var/lib/mci-flatpak-education-done
RemainAfterExit=yes
TimeoutStartSec=600
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

    # Installations-Skript erstellen
    cat > "${target}/usr/local/bin/mci-flatpak-education.sh" <<'SCRIPT'
#!/bin/bash
# MCI Coaching OS - Bildungs-Flatpaks automatisch installieren
# Wird beim ersten Boot ausgeführt

set -e

echo "========================================"
echo "MCI Coaching OS - Flatpak Bildungssoftware"
echo "========================================"

# Warten auf stabiles Netzwerk
for i in {1..30}; do
    if ping -c 1 flathub.org &>/dev/null; then
        break
    fi
    echo "Warte auf Netzwerk... ($i/30)"
    sleep 2
done

# Flathub hinzufügen falls nicht vorhanden
if ! flatpak remote-list | grep -q flathub; then
    echo "Füge Flathub Repository hinzu..."
    flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
fi

# Flatpak-Anwendungen installieren
SCRIPT

    # Flatpak-IDs zum Skript hinzufügen
    echo "FLATPAKS=(" >> "${target}/usr/local/bin/mci-flatpak-education.sh"
    for id in "${flatpak_ids[@]}"; do
        echo "    \"$id\"" >> "${target}/usr/local/bin/mci-flatpak-education.sh"
    done
    echo ")" >> "${target}/usr/local/bin/mci-flatpak-education.sh"

    cat >> "${target}/usr/local/bin/mci-flatpak-education.sh" <<'SCRIPT'

echo ""
echo "Installiere ${#FLATPAKS[@]} Flatpak-Anwendungen..."
echo ""

for app in "${FLATPAKS[@]}"; do
    echo "→ Installiere: $app"
    if flatpak install -y --noninteractive flathub "$app"; then
        echo "  ✓ Erfolgreich"
    else
        echo "  ✗ Fehlgeschlagen (wird übersprungen)"
    fi
done

echo ""
echo "========================================"
echo "Flatpak-Installation abgeschlossen!"
echo "========================================"
SCRIPT

    chmod +x "${target}/usr/local/bin/mci-flatpak-education.sh"

    # Service aktivieren
    chroot "${target}/" systemctl enable mci-flatpak-education.service 2>/dev/null || true
}

# ============================================================================
# LERNEINHEITEN KOPIEREN
# ============================================================================

copy_learning_units() {
    if [ "${ENABLE_LEARNING_UNITS}" != "true" ]; then
        return 0
    fi

    notify "Kopiere MCI Coaching OS Lerneinheiten..."

    # Zielverzeichnis erstellen
    mkdir -p ${target}/usr/share/mci-coaching-os/lerneinheiten

    # Lerneinheiten vom Installationsmedium kopieren
    if [ -d "/usr/share/mci-coaching-os/lerneinheiten" ]; then
        cp -r /usr/share/mci-coaching-os/lerneinheiten/* \
            ${target}/usr/share/mci-coaching-os/lerneinheiten/
        success "Lerneinheiten kopiert"
    else
        warn "Lerneinheiten-Verzeichnis nicht gefunden auf Installationsmedium"
    fi
}

# ============================================================================
# DESKTOP-VERKNÜPFUNG ERSTELLEN
# ============================================================================

create_desktop_shortcut() {
    if [ "${ENABLE_LEARNING_UNITS}" != "true" ]; then
        return 0
    fi

    notify "Erstelle Desktop-Verknüpfung für Lerneinheiten..."

    # Verzeichnis für Skeleton-Desktop erstellen
    # (wird für neue Benutzer kopiert)
    mkdir -p ${target}/etc/skel/Desktop

    cat <<'EOF' > ${target}/etc/skel/Desktop/lerneinheiten.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=MCI Lerneinheiten
Name[de]=MCI Lerneinheiten
Comment=Lernmaterialien für Informatik
Comment[de]=Lernmaterialien für Informatik
Exec=dolphin /usr/share/mci-coaching-os/lerneinheiten
Icon=folder-documents
Terminal=false
Categories=Education;
EOF

    chmod +x ${target}/etc/skel/Desktop/lerneinheiten.desktop

    success "Desktop-Verknüpfung erstellt"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_education_info() {
    if [ "${ENABLE_LEARNING_UNITS}" != "true" ]; then
        return 0
    fi

    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   BILDUNGS-ÜBERSICHT                           ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "System-Pakete (apt - sofort verfügbar):"
    echo "  • Python 3 mit IDLE und pip"
    echo "  • SQLite (Kommandozeile)"
    echo "  • Terminal-Tools: htop, tree, nano, curl, git"
    echo ""
    echo "Flatpak-Anwendungen (beim ersten Boot installiert):"
    echo "  • LibreOffice - Komplettes Office-Paket"
    echo "  • GIMP - Professionelle Bildbearbeitung"
    echo "  • Inkscape - Vektorgrafik-Editor"
    echo "  • Geany - Leichtgewichtiger Code-Editor"
    echo "  • DB Browser for SQLite - Datenbank-GUI"
    echo "  • Kalzium - Interaktives Periodensystem"
    echo ""
    echo "Lerneinheiten:"
    echo "  Pfad: /usr/share/mci-coaching-os/lerneinheiten/"
    echo "  Desktop-Verknüpfung: 'MCI Lerneinheiten'"
    echo ""
    echo "Hinweis: Flatpak-Apps werden beim ersten Start automatisch"
    echo "         installiert (Internetverbindung erforderlich)."
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_education() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 10: BILDUNGSPAKETE INSTALLIEREN             ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    install_education_packages      # System-Pakete (apt)
    setup_education_flatpaks        # Flatpak-Apps (First-Boot)
    copy_learning_units
    create_desktop_shortcut
    show_education_info

    log "Education-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_education
fi
