#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Debootstrap
# ============================================================================
# Dieses Modul installiert das Debian-Basissystem mittels Debootstrap.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Debootstrap?
# ============================================================================
# Debootstrap ist ein spezielles Werkzeug, das Debian "von Null" auf
# eine leere Partition installiert. Es lädt die absolut notwendigen
# Pakete herunter und richtet ein funktionierendes Minimalsystem ein.
#
# Das ist wie das Fundament eines Hauses - darauf bauen wir dann
# KDE Plasma, den Installer und die Lernmaterialien auf.
# ============================================================================

# ============================================================================
# DEBOOTSTRAP AUSFÜHREN
# ============================================================================

run_debootstrap() {
    # Prüfen ob bereits installiert
    if [ -f ${target}/etc/debian_version ]; then
        echo "Debian bereits installiert auf ${target}"
        return 0
    fi

    step_dialog "Debootstrap" \
"Jetzt wird ein minimales Debian-System installiert." \
"FÜR SCHÜLER: Was ist Debootstrap?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Debootstrap ist ein spezielles Werkzeug, das Debian 'von Null' auf
eine leere Partition installiert. Es lädt die absolut notwendigen
Pakete herunter und richtet ein funktionierendes Minimalsystem ein.

Das ist wie das Fundament eines Hauses - darauf bauen wir dann
KDE Plasma, den Installer und die Lernmaterialien auf.

Dieser Schritt dauert einige Minuten..."

    notify "Installiere Debian auf ${target}..."
    debootstrap ${DEBIAN_VERSION} ${target} http://deb.debian.org/debian

    success "Debian-Basissystem installiert"
}

# ============================================================================
# BIND-MOUNTS EINRICHTEN
# ============================================================================

setup_bind_mounts() {
    if mountpoint -q "${target}/proc"; then
        echo "Bind-Mounts bereits eingerichtet auf ${target}"
        return 0
    fi

    notify "Richte Bind-Mounts ein..."

    mount -t proc none ${target}/proc
    mount --make-rslave --rbind /sys ${target}/sys
    mount --make-rslave --rbind /dev ${target}/dev
    mount --make-rslave --rbind /run ${target}/run
    mount --make-rslave --rbind /var/tmp ${target}/var/tmp
    mount -t tmpfs tmpfs ${target}/boot

    success "Bind-Mounts eingerichtet"
}

# ============================================================================
# LOCALES VORKONFIGURIEREN
# ============================================================================

preconfigure_locales() {
    notify "Konfiguriere Locales..."

    echo "locales locales/locales_to_be_generated multiselect de_DE.UTF-8 UTF-8, en_US.UTF-8 UTF-8" | \
        chroot ${target}/ debconf-set-selections

    success "Locales vorkonfiguriert"
}

# ============================================================================
# 32-BIT AKTIVIEREN
# ============================================================================

enable_multiarch() {
    notify "Aktiviere 32-Bit Unterstützung..."

    chroot ${target}/ dpkg --add-architecture i386

    success "32-Bit Architektur aktiviert"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

run_bootstrap() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 3: BASISSYSTEM INSTALLIEREN                 ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    run_debootstrap
    setup_bind_mounts
    preconfigure_locales
    enable_multiarch

    success "Bootstrap abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    run_bootstrap
fi
