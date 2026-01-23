#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Benutzer-Einrichtung
# ============================================================================
# Dieses Modul erstellt den Live-Benutzer für das Installer-Image.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist ein Live-System?
# ============================================================================
# Das Installer-Image ist ein "Live-System" - ein Betriebssystem, das
# direkt vom USB-Stick läuft, ohne auf der Festplatte installiert zu sein.
#
# Der Benutzer "live" wird automatisch eingeloggt und kann dann
# den MCI Coaching OS Installer starten.
# ============================================================================

# ============================================================================
# ROOT-PASSWORT SETZEN
# ============================================================================

setup_root_password() {
    if grep -qs 'root:\$' ${target}/etc/shadow; then
        echo "Root-Passwort bereits gesetzt"
        return 0
    fi

    notify "Setze Root-Passwort..."

    echo "root:live" > ${target}/tmp/passwd
    chroot ${target}/ bash -c "chpasswd < /tmp/passwd"
    rm -f ${target}/tmp/passwd

    success "Root-Passwort gesetzt"
}

# ============================================================================
# LIVE-BENUTZER ERSTELLEN
# ============================================================================

create_live_user() {
    if grep -qs "^${USERNAME}:" ${target}/etc/shadow; then
        echo "Benutzer '${USERNAME}' existiert bereits"
        return 0
    fi

    notify "Erstelle Live-Benutzer '${USERNAME}'..."

    chroot ${target}/ useradd -m ${USERNAME} -s /bin/bash -G sudo
    echo "${USERNAME}:live" > ${target}/tmp/passwd
    chroot ${target}/ bash -c "chpasswd < /tmp/passwd"
    rm -f ${target}/tmp/passwd

    success "Benutzer '${USERNAME}' erstellt"
}

# ============================================================================
# FSTAB KONFIGURIEREN
# ============================================================================

setup_fstab() {
    notify "Konfiguriere fstab..."

    mkdir -p ${target}/root/btrfs1

    cat <<EOF > ${target}/etc/fstab
# ============================================================================
# MCI Coaching OS Installer - Dateisystem-Tabelle
# ============================================================================

PARTUUID=${installer_image_uuid} / btrfs defaults,subvol=@,x-systemd.growfs 0 1
PARTUUID=${installer_image_uuid} /home btrfs defaults,subvol=@home 0 1
PARTUUID=${installer_image_uuid} /root/btrfs1 btrfs defaults,subvolid=5 0 1
PARTUUID=${efi_uuid} /boot/efi vfat defaults,umask=077 0 2
EOF

    success "fstab konfiguriert"
}

# ============================================================================
# EFI-PARTITION MOUNTEN
# ============================================================================

mount_efi_partition() {
    if mountpoint -q "${target}/boot/efi"; then
        echo "EFI-Partition bereits gemountet"
        return 0
    fi

    notify "Mounte EFI-Partition..."

    mkdir -p ${target}/boot/efi
    mount "${efi_device}" ${target}/boot/efi -o umask=077

    success "EFI-Partition gemountet"
}

# ============================================================================
# AUTOLOGIN KONFIGURIEREN
# ============================================================================

setup_autologin() {
    notify "Konfiguriere Autologin..."

    # SDDM (KDE)
    mkdir -p ${target}/etc/sddm.conf.d/
    install_file etc/sddm.conf.d/autologin.conf

    # GDM3 (falls vorhanden)
    mkdir -p ${target}/etc/gdm3
    install_file etc/gdm3/daemon.conf

    # LightDM (falls vorhanden)
    mkdir -p ${target}/etc/lightdm/lightdm.conf.d
    install_file etc/lightdm/lightdm.conf.d/10-autologin.conf

    success "Autologin konfiguriert"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_users() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 7: BENUTZER EINRICHTEN                      ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    setup_root_password
    create_live_user
    setup_fstab
    mount_efi_partition
    setup_autologin

    success "Benutzer-Einrichtung abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_users
fi
