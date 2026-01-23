#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Basis-Pakete
# ============================================================================
# Dieses Modul installiert alle grundlegenden Pakete für das System:
# - Kernel und Firmware
# - Boot-System (systemd-boot, dracut)
# - Netzwerk und Sicherheit
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist ein Paket?
# ============================================================================
# Ein "Paket" ist eine Sammlung von Dateien, die zusammen ein Programm
# oder eine Funktion bereitstellen. Beispiele:
#
#   - linux-image-amd64: Der Linux-Kernel (das Herz des Systems)
#   - firmware-linux: Treiber für Hardware
#   - network-manager: Netzwerkverwaltung
#
# Pakete haben "Abhängigkeiten" - wenn du A installierst, brauchst du
# vielleicht auch B. APT löst das automatisch!
#
# ┌─────────────────────────────────────────────────────────────┐
# │                    PAKET-KATEGORIEN                         │
# ├─────────────────────────────────────────────────────────────┤
# │  Kategorie        │  Beispiele                              │
# ├───────────────────┼─────────────────────────────────────────┤
# │  Kernel           │  linux-image-amd64, linux-headers-...   │
# │  Firmware         │  firmware-linux, firmware-iwlwifi       │
# │  Boot             │  systemd-boot, dracut, shim-signed      │
# │  Sicherheit       │  cryptsetup, tpm2-tools                 │
# │  Netzwerk         │  network-manager                        │
# └───────────────────┴─────────────────────────────────────────┘
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - DISABLE_LUKS: true/false für Verschlüsselung
# - ENABLE_MOK_SIGNED_UKI: true/false für Secure Boot

# ============================================================================
# ESSENTIELLE PAKETE INSTALLIEREN
# ============================================================================

install_base_packages() {
    notify "Installiere Basis-Pakete..."

    cat <<'EOF' > ${target}/tmp/run_base.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# Grundlegende System-Pakete
apt install -y \
    locales \
    tasksel \
    network-manager \
    sudo \
    adduser \
    passwd \
    console-setup \
    btrfsmaintenance

# Boot-System (systemd-boot mit UKI-Unterstützung)
apt install -y \
    systemd \
    shim-signed \
    systemd-boot \
    systemd-boot-efi-amd64-signed \
    systemd-ukify \
    sbsigntool \
    dracut

# Dateisystem-Werkzeuge
apt install -y \
    btrfs-progs \
    dosfstools

# Verschlüsselung und TPM
apt install -y \
    cryptsetup \
    tpm2-tools \
    tpm-udev

# Workaround für Bug: https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1095646
# Verhindert doppelten initrd-Aufruf
ln -sf /dev/null /etc/kernel/install.d/50-dracut.install

EOF
    chroot ${target}/ bash /tmp/run_base.sh
    rm -f ${target}/tmp/run_base.sh

    success "Basis-Pakete installiert"
}

# ============================================================================
# KERNEL UND FIRMWARE INSTALLIEREN
# ============================================================================

install_kernel_firmware() {
    notify "Installiere Kernel und Firmware..."

    cat <<'EOF' > ${target}/tmp/run_kernel.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# Linux-Kernel
apt install -y linux-image-amd64

# Initramfs-Tools entfernen (wir verwenden dracut)
apt install -y dracut initramfs-tools- initramfs-tools-core- initramfs-tools-bin- \
    busybox- klibc-utils- libklibc-

# Allgemeine Firmware
apt install -y firmware-linux

# WLAN-Firmware (verschiedene Hersteller)
apt install -y \
    firmware-iwlwifi \
    firmware-atheros \
    firmware-realtek \
    firmware-brcm80211 \
    firmware-libertas \
    firmware-ti-connectivity \
    firmware-zd1211 \
    atmel-firmware \
    bluez-firmware

# AMD/Intel Grafik-Firmware
apt install -y \
    firmware-amd-graphics \
    firmware-intel-misc \
    firmware-intel-sound

# Server/Enterprise-Firmware
apt install -y \
    firmware-bnx2 \
    firmware-bnx2x \
    firmware-cavium \
    firmware-myricom \
    firmware-netronome \
    firmware-netxen \
    firmware-qcom-soc \
    firmware-qlogic \
    firmware-misc-nonfree || true

# Weitere Boot-relevante Pakete
apt install -y \
    systemd-timesyncd \
    plymouth-themes \
    polkitd \
    lvm2 \
    mdadm

# systemd-networkd deaktivieren (kämpft mit NetworkManager)
systemctl disable systemd-networkd.service || true
systemctl disable systemd-networkd.socket || true
systemctl disable systemd-networkd-wait-online.service || true

EOF
    chroot ${target}/ bash /tmp/run_kernel.sh
    rm -f ${target}/tmp/run_kernel.sh

    success "Kernel und Firmware installiert"
}

# ============================================================================
# DRACUT KONFIGURIEREN
# ============================================================================
# Dracut erstellt das initramfs (Initial RAM Filesystem).
# Das initramfs ist eine minimale Linux-Umgebung, die beim Booten
# geladen wird, bevor das richtige System startet.
# ============================================================================

configure_dracut() {
    notify "Konfiguriere Dracut..."

    # Btrfs-Modul aktivieren
    mkdir -p ${target}/etc/dracut.conf.d

    cat <<'EOF' > ${target}/etc/dracut.conf.d/89-btrfs.conf
# Btrfs-Unterstützung für Root-Dateisystem
add_dracutmodules+=" systemd btrfs "
EOF

    # LUKS-Module falls Verschlüsselung aktiv
    if [ "${DISABLE_LUKS}" != "true" ]; then
        cat <<'EOF' > ${target}/etc/dracut.conf.d/90-luks.conf
# Verschlüsselungs-Unterstützung (LUKS + TPM)
add_dracutmodules+=" crypt tpm2-tss "
EOF
    fi

    success "Dracut konfiguriert"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_packages() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 6: BASIS-PAKETE INSTALLIEREN                ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    install_base_packages
    install_kernel_firmware
    configure_dracut

    log "Packages-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_packages
fi
