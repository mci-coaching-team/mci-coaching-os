#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Benutzer-Einrichtung
# ============================================================================
# Dieses Modul erstellt den Hauptbenutzer und richtet SSH ein.
# Es konfiguriert auch sudo-Rechte für administrative Aufgaben.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was sind Benutzerkonten?
# ============================================================================
# Linux ist ein Mehrbenutzersystem - mehrere Personen können den
# gleichen Computer verwenden, jeder mit eigenen Dateien und Einstellungen.
#
# Wichtige Benutzer-Typen:
# ┌─────────────────────────────────────────────────────────────┐
# │  Typ           │  Beschreibung                              │
# ├────────────────┼────────────────────────────────────────────┤
# │  root          │  Administrator - kann ALLES                │
# │  sudo-Benutzer │  Normaler Nutzer + Admin bei Bedarf       │
# │  Normaler User │  Nur eigene Dateien, keine System-Änderung │
# └────────────────┴────────────────────────────────────────────┘
#
# Warum nicht immer als root arbeiten?
# - Ein Fehler kann das ganze System zerstören
# - Malware hätte volle Kontrolle
# - Aus Versehen wichtige Dateien löschen
#
# Deshalb: Normaler Benutzer + sudo für Admin-Aufgaben!
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - USERNAME: Benutzername
# - USER_FULL_NAME: Vollständiger Name
# - USER_PASSWORD: Benutzer-Passwort
# - SSH_PUBLIC_KEY: SSH-Schlüssel (optional)

# ============================================================================
# BENUTZER ERSTELLEN
# ============================================================================

create_user() {
    if [ -z "${USERNAME}" ]; then
        warn "Kein Benutzername angegeben - überspringe Benutzer-Erstellung"
        return 0
    fi

    # Prüfen ob Benutzer bereits existiert
    if grep -qs "^${USERNAME}:" ${target}/etc/shadow; then
        echo "Benutzer '${USERNAME}' existiert bereits"
        return 0
    fi

    notify "Erstelle Benutzer '${USERNAME}'..."

    # Benutzer erstellen (ohne Passwort-Prompt)
    chroot ${target}/ bash -c "adduser ${USERNAME} --disabled-password --gecos '${USER_FULL_NAME}'"

    # Zur sudo-Gruppe hinzufügen (Admin-Rechte)
    chroot ${target}/ bash -c "adduser ${USERNAME} sudo"

    # Passwort setzen (falls angegeben)
    if [ ! -z "${USER_PASSWORD}" ]; then
        echo "${USERNAME}:${USER_PASSWORD}" > ${target}/tmp/passwd
        chroot ${target}/ bash -c "chpasswd < /tmp/passwd"
        rm -f ${target}/tmp/passwd
    fi

    success "Benutzer '${USERNAME}' erstellt und zu sudo hinzugefügt"
}

# ============================================================================
# SSH-SCHLÜSSEL EINRICHTEN
# ============================================================================
# SSH (Secure Shell) ermöglicht sichere Fernzugriffe auf den Computer.
# Ein SSH-Schlüssel ist sicherer als ein Passwort:
# - Kann nicht erraten werden
# - Keine Passwort-Übertragung nötig
# - Kann mit Passphrase geschützt werden
# ============================================================================

setup_ssh_keys() {
    if [ -z "${SSH_PUBLIC_KEY}" ]; then
        return 0
    fi

    notify "Richte SSH-Schlüssel ein..."

    # SSH-Verzeichnis für root erstellen
    mkdir -p ${target}/root/.ssh
    chmod 700 ${target}/root/.ssh
    echo "${SSH_PUBLIC_KEY}" > ${target}/root/.ssh/authorized_keys
    chmod 600 ${target}/root/.ssh/authorized_keys

    # SSH-Verzeichnis für Benutzer erstellen
    if [ ! -z "${USERNAME}" ]; then
        mkdir -p ${target}/home/${USERNAME}/.ssh
        chmod 700 ${target}/home/${USERNAME}/.ssh
        echo "${SSH_PUBLIC_KEY}" > ${target}/home/${USERNAME}/.ssh/authorized_keys
        chmod 600 ${target}/home/${USERNAME}/.ssh/authorized_keys
        chroot ${target}/ chown -R ${USERNAME} /home/${USERNAME}/.ssh
    fi

    success "SSH-Schlüssel eingerichtet"
}

# ============================================================================
# SSH-SERVER INSTALLIEREN
# ============================================================================

install_ssh_server() {
    if [ -z "${SSH_PUBLIC_KEY}" ]; then
        return 0
    fi

    notify "Installiere SSH-Server..."

    chroot ${target}/ apt install -y openssh-server

    success "SSH-Server installiert"
}

# ============================================================================
# POPULARITY-CONTEST (DSGVO-HINWEIS)
# ============================================================================
# Popularity-Contest sendet anonyme Statistiken an Debian.
# Dies ist standardmäßig DEAKTIVIERT für DSGVO-Konformität.
# ============================================================================

configure_popcon() {
    if [ "${ENABLE_POPCON}" != "true" ]; then
        return 0
    fi

    warn "Popularity-Contest aktiviert - anonyme Statistiken werden gesendet"
    notify "Installiere Popularity-Contest..."

    cat <<'EOF' > ${target}/tmp/run_popcon.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

echo "popularity-contest popularity-contest/participate boolean true" | debconf-set-selections
apt install -y popularity-contest
EOF

    chroot ${target}/ bash /tmp/run_popcon.sh
    rm -f ${target}/tmp/run_popcon.sh

    success "Popularity-Contest installiert"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_user_info() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   BENUTZER-ÜBERSICHT                           ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    if [ ! -z "${USERNAME}" ]; then
        echo "Benutzername:     ${USERNAME}"
        echo "Vollständiger Name: ${USER_FULL_NAME}"
        echo "sudo-Rechte:      Ja"
    fi
    echo ""
    if [ ! -z "${SSH_PUBLIC_KEY}" ]; then
        echo "SSH-Zugang:       Aktiviert"
        echo "SSH-Schlüssel:    Hinterlegt für root und ${USERNAME}"
    else
        echo "SSH-Zugang:       Nicht konfiguriert"
    fi
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_users() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 8: BENUTZER EINRICHTEN                      ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    create_user
    setup_ssh_keys
    install_ssh_server
    configure_popcon
    show_user_info

    log "Users-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_users
fi
