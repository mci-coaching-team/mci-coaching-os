#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Bootloader & Kernel
# ============================================================================
# Dieses Modul installiert den Kernel und konfiguriert den Bootloader.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist der Kernel?
# ============================================================================
# Der Kernel ist das 'Gehirn' von Linux. Er:
# - Verwaltet die Hardware (CPU, RAM, Festplatten)
# - Teilt die Rechenzeit zwischen Programmen auf
# - Steuert Geräte wie Tastatur, Maus, Netzwerk
#
# Ohne Kernel würde kein Programm funktionieren!
# ============================================================================

# ============================================================================
# DRACUT KONFIGURIEREN
# ============================================================================

configure_dracut() {
    notify "Konfiguriere Dracut..."

    mkdir -p ${target}/etc/dracut.conf.d

    cat <<EOF > ${target}/etc/dracut.conf.d/90-mci.conf
# MCI Coaching OS - Dracut-Konfiguration
add_dracutmodules+=" systemd "
omit_dracutmodules+=" lvm dmraid mdraid "
kernel_cmdline="${kernel_params}"
use_fstab="yes"
add_fstab+=" /etc/fstab "
hostonly="no"
EOF

    cat <<EOF > ${target}/etc/kernel/cmdline
${kernel_params}
EOF

    success "Dracut konfiguriert"
}

# ============================================================================
# INSTALLER-PAKETE INSTALLIEREN
# ============================================================================

install_installer_packages() {
    step_dialog "Installer-Pakete" \
"Jetzt werden die Pakete installiert, die der Installer benötigt." \
"FÜR SCHÜLER: Was sind diese Pakete?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
- systemd-boot: Moderner Bootloader für UEFI-Systeme
- dracut: Erstellt die initramfs (Mini-Linux beim Start)
- cryptsetup: Ermöglicht Festplattenverschlüsselung (LUKS)
- debootstrap: Installiert Debian von Grund auf neu"

    notify "Installiere Installer-Pakete..."

    mkdir -p ${target}/etc/systemd/system

    cat <<'EOF' > ${target}/tmp/run_installer_pkgs.sh
#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt update -y
apt upgrade -y
apt install -y debootstrap uuid-runtime pv
apt install -y curl systemd-boot systemd-boot-efi-amd64-signed shim-signed \
    systemd-repart dracut cryptsetup nvidia-detect
apt purge initramfs-tools initramfs-tools-core initramfs-tools-bin \
    busybox klibc-utils libklibc -y || true

# NetworkManager aktivieren, systemd-networkd deaktivieren
systemctl enable NetworkManager.service
systemctl disable systemd-networkd.service || true
systemctl disable systemd-networkd.socket || true
systemctl disable systemd-networkd-wait-online.service || true
systemctl mask systemd-networkd-wait-online.service
systemctl disable apt-daily-upgrade.timer
systemctl disable apt-daily.timer
EOF

    chroot ${target}/ bash /tmp/run_installer_pkgs.sh
    rm -f ${target}/tmp/run_installer_pkgs.sh

    success "Installer-Pakete installiert"
}

# ============================================================================
# KERNEL INSTALLIEREN
# ============================================================================

install_kernel() {
    step_dialog "Linux-Kernel" \
"Der Linux-Kernel wird installiert - das Herzstück des Betriebssystems." \
"FÜR SCHÜLER: Was ist der Kernel?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Der Kernel ist das 'Gehirn' von Linux. Er:
- Verwaltet die Hardware (CPU, RAM, Festplatten)
- Teilt die Rechenzeit zwischen Programmen auf
- Steuert Geräte wie Tastatur, Maus, Netzwerk

Ohne Kernel würde kein Programm funktionieren!"

    notify "Installiere Linux-Kernel..."

    cat <<'EOF' > ${target}/tmp/run_kernel.sh
#!/bin/bash
set -euo pipefail

# Workaround: https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1095646
ln -sf /dev/null /etc/kernel/install.d/50-dracut.install

export DEBIAN_FRONTEND=noninteractive
apt install -y linux-image-amd64
EOF

    chroot ${target}/ bash /tmp/run_kernel.sh
    rm -f ${target}/tmp/run_kernel.sh

    success "Linux-Kernel installiert"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_bootloader() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 8: BOOTLOADER & KERNEL                      ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    configure_dracut
    install_installer_packages
    install_kernel

    success "Bootloader & Kernel konfiguriert"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_bootloader
fi
