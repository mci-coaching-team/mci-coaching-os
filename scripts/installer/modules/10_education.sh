#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Bildungspakete und Lerneinheiten
# ============================================================================
# Dieses Modul installiert Software und Materialien für den Informatik-
# unterricht. Es enthält Programmiersprachen, Datenbank-Tools und mehr.
#
# Copyright (C) 2025 Meik Cierpka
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
# │  Programmierung  │  Python, IDLE, Geany                    │
# │  Datenbanken     │  SQLite, DB Browser for SQLite          │
# │  Office          │  LibreOffice (Writer, Calc, Impress)    │
# │  Grafik          │  GIMP, Inkscape                         │
# │  Terminal        │  htop, tree, nano, curl                 │
# │  Mathe/Natur     │  Kalzium (Periodensystem)               │
# └─────────────────────────────────────────────────────────────┘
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

    notify "Installiere Bildungspakete..."

    cat <<'EOF' > ${target}/tmp/run_education.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# ============================================================================
# PROGRAMMIERUNG
# ============================================================================
# Python ist die beliebteste Einsteiger-Programmiersprache

# Python und Paketmanager
apt install -y python3 python3-pip python3-venv

# IDLE: Python-IDE für Anfänger (mit dem Turtle-Modul!)
apt install -y idle

# Geany: Leichtgewichtiger Code-Editor für viele Sprachen
apt install -y geany

# ============================================================================
# DATENBANKEN
# ============================================================================
# SQLite ist perfekt zum Lernen - keine Server-Einrichtung nötig

# SQLite Kommandozeilen-Tool
apt install -y sqlite3

# Grafische Oberfläche für SQLite
apt install -y sqlitebrowser || true

# ============================================================================
# OFFICE & PRODUKTIVITÄT
# ============================================================================
# LibreOffice mit deutschen Sprachpaketen

apt install -y libreoffice libreoffice-l10n-de libreoffice-help-de

# ============================================================================
# BILDBEARBEITUNG
# ============================================================================

# GIMP: Bildbearbeitung (wie Photoshop, aber kostenlos)
apt install -y gimp || true

# Inkscape: Vektorgrafik (wie Illustrator, aber kostenlos)
apt install -y inkscape || true

# ============================================================================
# MATHEMATIK & NATURWISSENSCHAFTEN
# ============================================================================

# Kalzium: Interaktives Periodensystem
apt install -y kalzium || true

# ============================================================================
# TERMINAL-WERKZEUGE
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

    success "Bildungspakete installiert"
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
    echo "Installierte Bildungssoftware:"
    echo "  - Python 3 mit IDLE"
    echo "  - Geany (Code-Editor)"
    echo "  - SQLite + DB Browser"
    echo "  - LibreOffice (komplett)"
    echo "  - GIMP & Inkscape"
    echo ""
    echo "Lerneinheiten:"
    echo "  Pfad: /usr/share/mci-coaching-os/lerneinheiten/"
    echo "  Desktop-Verknüpfung: 'MCI Lerneinheiten'"
    echo ""
    echo "Erste Schritte nach dem Login:"
    echo "  1. Öffne 'MCI Lerneinheiten' auf dem Desktop"
    echo "  2. Starte mit '01-linux-grundlagen'"
    echo "  3. Probiere IDLE für Python aus"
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

    install_education_packages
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
