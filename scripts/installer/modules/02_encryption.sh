#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Verschlüsselung (LUKS)
# ============================================================================
# Dieses Modul richtet die LUKS-Verschlüsselung für die Root-Partition ein.
# LUKS (Linux Unified Key Setup) schützt alle Daten auf der Festplatte.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Warum Verschlüsselung?
# ============================================================================
# Stell dir vor, jemand stiehlt deinen Laptop. Ohne Verschlüsselung kann
# diese Person alle deine Dateien lesen - Fotos, Dokumente, Passwörter!
#
# Mit LUKS-Verschlüsselung sind alle Daten "verschlüsselt" (codiert).
# Ohne das richtige Passwort sieht man nur Datenmüll.
#
# ┌─────────────────────────────────────────────────────────────┐
# │              LUKS-Verschlüsselung                           │
# ├─────────────────────────────────────────────────────────────┤
# │  Festplatte (verschlüsselt)   →   Schlüssel   →   Daten    │
# │  [#@!$%^&*()_+={}|]           →   Passwort    →   Fotos    │
# │  [Unlesbarer Datenmüll]       →   oder TPM    →   Dateien  │
# └─────────────────────────────────────────────────────────────┘
#
# DSGVO-Hinweis:
# Die DSGVO (Datenschutz-Grundverordnung) empfiehlt Verschlüsselung
# zum Schutz personenbezogener Daten. In Schulen ist das besonders wichtig!
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - main_partition: Pfad zur Root-Partition
# - LUKS_PASSWORD: Benutzer-Passwort für Verschlüsselung
# - DISABLE_LUKS: true/false
# - ENABLE_TPM: true/false

KEYFILE=luks.key
luks_device_name=root

# ============================================================================
# LUKS-PASSWORT HINZUFÜGEN
# ============================================================================
# LUKS unterstützt mehrere Schlüssel (Key Slots).
# Wir fügen das Benutzer-Passwort als zweiten Schlüssel hinzu.
# Der erste Schlüssel ist die Schlüsseldatei (für automatisches Entsperren).
# ============================================================================

add_luks_password() {
    if [ "${DISABLE_LUKS}" == "true" ]; then
        warn "Verschlüsselung ist deaktiviert - überspringe"
        return 0
    fi

    notify "Füge LUKS-Passwort hinzu..."

    # Passwort temporär in Datei schreiben (sicherer als Kommandozeile)
    echo -n "${LUKS_PASSWORD}" > /tmp/passwd

    # Passwort als zusätzlichen Schlüssel hinzufügen
    cryptsetup --key-file=${KEYFILE} luksAddKey "${main_partition}" /tmp/passwd

    # Temporäre Datei sofort löschen (Sicherheit!)
    rm -f /tmp/passwd

    # LUKS-UUID speichern (wird für Boot-Konfiguration benötigt)
    cryptsetup luksUUID "${main_partition}" > luks.uuid

    success "LUKS-Passwort erfolgreich hinzugefügt"
}

# ============================================================================
# LUKS-CONTAINER ÖFFNEN
# ============================================================================
# Nach dem Öffnen ist die Partition unter /dev/mapper/root verfügbar.
# ============================================================================

open_luks_container() {
    if [ "${DISABLE_LUKS}" == "true" ]; then
        # Ohne Verschlüsselung: Root-Device ist die Partition direkt
        root_device=${main_partition}
        return 0
    fi

    root_device=/dev/mapper/${luks_device_name}

    # Prüfen ob bereits geöffnet
    if [ -e ${root_device} ]; then
        echo "LUKS-Container bereits geöffnet"
        return 0
    fi

    notify "Öffne LUKS-Container..."

    cryptsetup luksOpen ${main_partition} ${luks_device_name} --key-file ${KEYFILE}

    success "LUKS-Container geöffnet: ${root_device}"
}

# ============================================================================
# KERNEL-PARAMETER FÜR BOOT
# ============================================================================
# Diese Parameter werden dem Kernel beim Booten übergeben.
# Sie sagen dem Kernel, wo das Root-Dateisystem ist und wie er
# die Verschlüsselung entsperren soll.
# ============================================================================

setup_kernel_params() {
    # Basis-Parameter für Btrfs
    kernel_params="rw quiet rootfstype=btrfs rootflags=${FSFLAGS},subvol=@ rd.auto=1 splash"

    if [ "${DISABLE_LUKS}" != "true" ]; then
        # LUKS-Parameter hinzufügen
        # rd.luks.options=tpm2-device=auto: Versucht automatisch TPM zu nutzen
        kernel_params="rd.luks.options=tpm2-device=auto ${kernel_params}"
    fi

    export kernel_params
}

# ============================================================================
# LUKS-INFORMATIONEN ANZEIGEN
# ============================================================================
# Zeigt Details zur Verschlüsselung an (für Debugging/Lernen).
# ============================================================================

show_luks_info() {
    if [ "${DISABLE_LUKS}" == "true" ]; then
        echo "Verschlüsselung: DEAKTIVIERT"
        return 0
    fi

    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                 VERSCHLÜSSELUNGS-DETAILS                       ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "LUKS-Version:    $(cryptsetup luksDump ${main_partition} | grep "Version:" | awk '{print $2}')"
    echo "LUKS-UUID:       $(cat luks.uuid 2>/dev/null || echo 'N/A')"
    echo "Cipher:          $(cryptsetup luksDump ${main_partition} | grep "Cipher:" | awk '{print $2}')"
    echo "Key Slots:       $(cryptsetup luksDump ${main_partition} | grep -c "ENABLED")"
    echo "TPM aktiviert:   ${ENABLE_TPM}"
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_encryption() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 2: VERSCHLÜSSELUNG EINRICHTEN               ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    # Erklärung für Anfänger anzeigen
    if declare -f show_student_box &>/dev/null; then
        if [ "${DISABLE_LUKS}" != "true" ]; then
            show_student_box "Warum Verschlüsselung?" \
"Stell dir vor, jemand stiehlt deinen Laptop. Ohne Verschlüsselung
kann diese Person alle deine Dateien lesen - Fotos, Dokumente,
Passwörter! Mit LUKS-Verschlüsselung sind alle Daten geschützt.

  ┌─────────────────────────────────────────────────────────────┐
  │              Wie LUKS funktioniert:                          │
  ├─────────────────────────────────────────────────────────────┤
  │  Festplatte (verschlüsselt)  →  Schlüssel  →  Deine Daten   │
  │  [#@!\$%^&*()_+={}|...]       →  Passwort   →  Lesbar!       │
  │  [Unlesbarer Datenmüll]      →  oder TPM   →  Fotos, Docs   │
  └─────────────────────────────────────────────────────────────┘

DSGVO-Hinweis: Verschlüsselung schützt personenbezogene Daten -
in Schulen besonders wichtig!"
        else
            show_student_box "Verschlüsselung deaktiviert" \
"HINWEIS: Du hast die Verschlüsselung deaktiviert.

Das bedeutet:
  • Deine Daten sind NICHT geschützt, wenn der Computer gestohlen wird
  • Jeder mit physischem Zugang kann alle Dateien lesen
  • Für sensible Daten (Schüler, Noten) ist das NICHT empfohlen!

Für Schulcomputer mit personenbezogenen Daten sollte
Verschlüsselung IMMER aktiviert sein (DSGVO)."
        fi
    fi

    add_luks_password
    open_luks_container
    setup_kernel_params
    show_luks_info

    # Variablen für nachfolgende Module exportieren
    export root_device
    export kernel_params
    export luks_device_name
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_encryption
fi
