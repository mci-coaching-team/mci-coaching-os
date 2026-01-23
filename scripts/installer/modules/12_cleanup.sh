#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Aufräumen und Abschluss
# ============================================================================
# Dieses Modul räumt temporäre Dateien auf und schließt die Installation ab.
# Es unmountet alle Dateisysteme und bereitet den Neustart vor.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was passiert beim Aufräumen?
# ============================================================================
# Nach der Installation müssen wir aufräumen:
#
# 1. CACHE LEEREN
#    apt hat Pakete heruntergeladen. Diese brauchen wir nicht mehr.
#    → Spart Speicherplatz
#
# 2. TEMPORÄRE DATEIEN LÖSCHEN
#    Skripte, die nur während der Installation gebraucht wurden.
#    → Sicherheit (keine Passwörter übrig)
#
# 3. DATEISYSTEME UNMOUNTEN
#    Vor dem Neustart müssen alle Dateisysteme sauber "ausgehängt"
#    werden. Sonst könnten Daten verloren gehen.
#    → Datenintegrität
#
# 4. VERSCHLÜSSELUNG SCHLIESSEN
#    Der LUKS-Container wird geschlossen.
#    → Sicherheit
#
# Erst danach ist der Computer bereit für den Neustart!
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - top_level_mount: Btrfs Top-Level Mount
# - SWAP_SIZE: Größe der Swap-Datei
# - DISABLE_LUKS: true/false
# - luks_device_name: Name des LUKS-Geräts
# - AFTER_INSTALLED_CMD: Optionaler Befehl nach Installation

# ============================================================================
# APT-CACHE AUFRÄUMEN
# ============================================================================

cleanup_apt_cache() {
    notify "Räume APT-Cache auf..."

    chroot ${target}/ apt autoremove -y
    chroot ${target}/ apt clean

    success "APT-Cache aufgeräumt"
}

# ============================================================================
# TEMPORÄRE DATEIEN LÖSCHEN
# ============================================================================

cleanup_temp_files() {
    notify "Lösche temporäre Dateien..."

    # Temporäre Skripte löschen
    rm -f ${target}/tmp/run*.sh
    rm -f ${target}/tmp/packages*.txt
    rm -f ${target}/tmp/passwd
    rm -f ${target}/tmp/mok.key

    success "Temporäre Dateien gelöscht"
}

# ============================================================================
# SWAP DEAKTIVIEREN
# ============================================================================

disable_swap() {
    if [ ${SWAP_SIZE:-0} -le 0 ]; then
        return 0
    fi

    if grep -qs "${target}/swap/swapfile" /proc/swaps; then
        notify "Deaktiviere Swap..."
        swapoff ${target}/swap/swapfile
        success "Swap deaktiviert"
    fi
}

# ============================================================================
# DATEISYSTEME UNMOUNTEN
# ============================================================================

unmount_filesystems() {
    notify "Unmounte alle Dateisysteme..."

    # Rekursiv unmounten (inkl. bind-mounts)
    umount -R ${target} 2>/dev/null || true

    # Top-Level unmounten
    umount -R ${top_level_mount} 2>/dev/null || true

    success "Dateisysteme unmountet"
}

# ============================================================================
# LUKS-CONTAINER SCHLIESSEN
# ============================================================================

close_luks() {
    if [ "${DISABLE_LUKS}" == "true" ]; then
        return 0
    fi

    notify "Schließe LUKS-Container..."

    cryptsetup luksClose ${luks_device_name} 2>/dev/null || true

    success "LUKS-Container geschlossen"
}

# ============================================================================
# AFTER-INSTALL BEFEHL AUSFÜHREN
# ============================================================================

run_after_install_cmd() {
    if [ -z "${AFTER_INSTALLED_CMD}" ]; then
        return 0
    fi

    notify "Führe After-Install-Befehl aus: ${AFTER_INSTALLED_CMD}"

    sh -c "${AFTER_INSTALLED_CMD}"

    success "After-Install-Befehl ausgeführt"
}

# ============================================================================
# INSTALLATIONS-ZUSAMMENFASSUNG
# ============================================================================

show_installation_summary() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║              INSTALLATION ERFOLGREICH!                         ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "MCI Coaching OS wurde erfolgreich installiert!"
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                     NÄCHSTE SCHRITTE                           ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "1. Installationsmedium entfernen (USB-Stick)"
    echo ""
    echo "2. Computer neu starten"
    echo "   → Beim ersten Start erscheint der MOK-Manager"
    echo "   → Wähle 'Enroll MOK' und gib das MOK-Passwort ein"
    echo ""
    echo "3. Mit deinem Benutzernamen anmelden"
    echo "   → Benutzername: ${USERNAME:-schueler}"
    echo ""
    echo "4. Lerneinheiten entdecken"
    echo "   → Desktop-Verknüpfung 'MCI Lerneinheiten'"
    echo "   → Oder: /usr/share/mci-coaching-os/lerneinheiten/"
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                     BEI PROBLEMEN                              ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Erste Hilfe:"
    echo "  - Strg+Alt+F2: Terminal-Konsole öffnen"
    echo "  - Strg+Alt+F1: Zurück zur grafischen Oberfläche"
    echo ""
    echo "Logs einsehen:"
    echo "  journalctl -b    # Boot-Log"
    echo "  dmesg            # Kernel-Meldungen"
    echo ""
    echo "Viel Erfolg mit MCI Coaching OS!"
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

run_cleanup() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 12: AUFRÄUMEN UND ABSCHLUSS                 ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    cleanup_apt_cache
    cleanup_temp_files
    disable_swap
    unmount_filesystems
    close_luks
    run_after_install_cmd
    show_installation_summary

    log "Installation erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    run_cleanup
fi
