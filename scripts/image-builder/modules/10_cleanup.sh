#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Aufräumen und Finalisieren
# ============================================================================
# Dieses Modul räumt auf und schließt die Image-Erstellung ab.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was passiert beim Aufräumen?
# ============================================================================
# Bevor das Image fertig ist, müssen wir:
# 1. Unnötige Pakete entfernen (spart Platz)
# 2. Logs und temporäre Dateien löschen
# 3. Alle Dateisysteme sauber unmounten
# ============================================================================

# ============================================================================
# SYSTEM AUFRÄUMEN
# ============================================================================

cleanup_system() {
    notify "Räume System auf..."

    chroot ${target}/ apt autoremove -y

    # Temporäre Dateien löschen
    rm -f ${target}/etc/machine-id
    rm -f ${target}/etc/crypttab
    rm -f ${target}/var/log/*log
    rm -f ${target}/var/log/apt/*log
    rm -f ${target}/tmp/*.sh
    rm -f ${target}/tmp/*.txt

    success "System aufgeräumt"
}

# ============================================================================
# SPEICHERPLATZ ANZEIGEN
# ============================================================================

show_disk_usage() {
    notify "Zeige Speicherplatz-Nutzung..."

    echo ""
    echo "Root-Partition:"
    df -h ${target}

    echo ""
    echo "Btrfs-Details:"
    btrfs filesystem df ${target}

    echo ""
    echo "EFI-Partition:"
    df -h ${target}/boot/efi

    echo ""
}

# ============================================================================
# DATEISYSTEME UNMOUNTEN
# ============================================================================

unmount_filesystems() {
    notify "Unmounte Dateisysteme..."

    sync
    umount -R ${target} 2>/dev/null || true
    umount -R /mnt/btrfs1 2>/dev/null || true

    success "Dateisysteme unmountet"
}

# ============================================================================
# ERFOLGS-DIALOG
# ============================================================================

show_success_dialog() {
    info_dialog "MCI Coaching OS - Image fertig!" \
"Das MCI Coaching OS Image wurde erfolgreich erstellt!

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
NÄCHSTE SCHRITTE:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

1. Image auf USB-Stick schreiben:
   sudo dd if=${DISK} of=mci-coaching-os.img bs=4M status=progress

2. USB-Stick an Zielcomputer anschließen

3. Von USB-Stick booten (F12 oder F2 beim Start)

4. MCI Coaching OS installieren

FÜR SCHÜLER: Was ist ein Image?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Ein Image ist wie ein Foto einer kompletten Festplatte.
Es enthält alles: Betriebssystem, Programme, Einstellungen.
Mit 'dd' können wir dieses Foto auf einen USB-Stick kopieren."

    echo ""
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║       MCI COACHING OS - IMAGE ERFOLGREICH ERSTELLT!              ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

run_cleanup() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 10: AUFRÄUMEN UND FINALISIEREN              ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    cleanup_system
    show_disk_usage
    unmount_filesystems
    show_success_dialog

    success "Image-Erstellung abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    run_cleanup
fi
