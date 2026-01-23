#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Installer kopieren
# ============================================================================
# Dieses Modul kompiliert und installiert die Installer-Anwendung.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was passiert hier?
# ============================================================================
# Der MCI Coaching OS Installer besteht aus zwei Teilen:
#
# 1. FRONTEND (Vue.js + JavaScript):
#    Das ist die Weboberfläche, die du im Browser siehst.
#    npm baut daraus optimierte HTML/CSS/JS-Dateien.
#
# 2. BACKEND (Go):
#    Das ist der Server, der im Hintergrund läuft.
#    Go kompiliert den Quellcode zu einer ausführbaren Datei.
# ============================================================================

# ============================================================================
# FRONTEND BAUEN
# ============================================================================

build_frontend() {
    step_dialog "Installer kompilieren" \
"Jetzt werden Frontend und Backend des Installers gebaut." \
"FÜR SCHÜLER: Was passiert hier?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Der MCI Coaching OS Installer besteht aus zwei Teilen:

1. FRONTEND (Vue.js + JavaScript):
   Das ist die Weboberfläche, die du im Browser siehst.
   npm baut daraus optimierte HTML/CSS/JS-Dateien.

2. BACKEND (Go):
   Das ist der Server, der im Hintergrund läuft.
   Go kompiliert den Quellcode zu einer ausführbaren Datei."

    notify "Baue Frontend..."

    (cd "${SCRIPT_DIR}/frontend" && npm install && npm run build)

    mkdir -p "${INSTALLER_FILES}/var/www/html/opinionated-debian-installer"
    cp -r ${SCRIPT_DIR}/frontend/dist/* "${INSTALLER_FILES}/var/www/html/opinionated-debian-installer"

    success "Frontend gebaut"
}

# ============================================================================
# BACKEND BAUEN
# ============================================================================

build_backend() {
    notify "Baue Backend..."

    (cd "${SCRIPT_DIR}/backend" && CGO_ENABLED=0 go build -v -ldflags="-s -w" -o opinionated-installer)

    success "Backend gebaut"
}

# ============================================================================
# INSTALLER-DATEIEN KOPIEREN
# ============================================================================

copy_installer_files() {
    notify "Kopiere Installer-Dateien..."

    # Haupt-Installer-Skript
    cp "${SCRIPT_DIR}/installer.sh" "${target}/"
    chmod +x ${target}/installer.sh

    # Web-Frontend
    mkdir -p ${target}/var/www/html
    install_file var/www/html/opinionated-debian-installer

    # Systemd-Services
    install_file etc/systemd/system/installer_backend.service
    chroot ${target}/ systemctl enable installer_backend

    # Installer-Konfiguration
    install_file boot/efi/installer.ini

    # Backend-Binary
    cp "${SCRIPT_DIR}/backend/opinionated-installer" "${target}/sbin/opinionated-installer"
    chmod +x ${target}/sbin/opinionated-installer

    # TUI-Service
    install_file etc/systemd/system/installer_tui.service

    success "Installer-Dateien kopiert"
}

# ============================================================================
# TUI/GUI KONFIGURIEREN
# ============================================================================

configure_tui() {
    notify "Konfiguriere TUI/GUI..."

    cat <<'EOF' > ${target}/tmp/run_tui.sh
#!/bin/bash
set -euo pipefail

if systemctl is-enabled display-manager.service; then
    echo "Login-Manager aktiv - TUI deaktiviert"
    systemctl disable installer_tui.service || true
    rm -f /etc/systemd/system/installer_tui.service
else
    echo "Kein Login-Manager - TUI aktiviert"
    systemctl enable installer_tui.service
fi
EOF

    chroot ${target}/ bash /tmp/run_tui.sh
    rm -f ${target}/tmp/run_tui.sh

    success "TUI/GUI konfiguriert"
}

# ============================================================================
# DESKTOP-VERKNÜPFUNGEN
# ============================================================================

setup_desktop_shortcuts() {
    notify "Erstelle Desktop-Verknüpfungen..."

    # Installer-Icon im Apps-Menü
    mkdir -p ${target}/usr/share/applications
    install_file usr/share/applications/installer.desktop

    # KDE Desktop-Icon
    mkdir -p ${target}/home/live/Desktop
    install_file home/live/Desktop/installer.desktop

    # KDE Welcome Center
    mkdir -p ${target}/home/live/.config
    install_file home/live/.config/plasma-welcomerc

    # Icons
    mkdir -p ${target}/usr/share/pixmaps
    install_file usr/share/pixmaps/Ceratopsian_installer.svg

    # Plasma Welcome Customization
    mkdir -p ${target}/usr/share/plasma/plasma-welcome
    install_file usr/share/plasma/plasma-welcome/intro-customization.desktop

    # Berechtigungen setzen
    chown -R 1000:1000 ${target}/home/live

    success "Desktop-Verknüpfungen erstellt"
}

# ============================================================================
# LERNEINHEITEN KOPIEREN
# ============================================================================

copy_learning_units() {
    if [ -d "${INSTALLER_FILES}/usr/share/mci-coaching-os" ]; then
        notify "Kopiere Lerneinheiten..."
        mkdir -p ${target}/usr/share/mci-coaching-os
        cp -r ${INSTALLER_FILES}/usr/share/mci-coaching-os/* \
            ${target}/usr/share/mci-coaching-os/
        success "Lerneinheiten kopiert"
    fi
}

# ============================================================================
# SYSTEMD-REPART KONFIGURIEREN
# ============================================================================

setup_repart() {
    notify "Konfiguriere systemd-repart..."

    mkdir -p ${target}/etc/repart.d
    install_file etc/repart.d/01-installer.conf

    success "systemd-repart konfiguriert"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_installer() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 9: INSTALLER INSTALLIEREN                   ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    build_frontend
    build_backend
    copy_installer_files
    configure_tui
    setup_desktop_shortcuts
    copy_learning_units
    setup_repart

    success "Installer installiert"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_installer
fi
