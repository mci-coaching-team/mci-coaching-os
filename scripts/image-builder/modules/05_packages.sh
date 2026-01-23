#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Image Builder: Paket-Installation
# ============================================================================
# Dieses Modul installiert alle Pakete für das Installer-Image.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was sind Pakete?
# ============================================================================
# Pakete sind vorgefertigte Software-Bündel. Statt Programme selbst
# zu kompilieren (aus Quellcode zu bauen), laden wir fertige Pakete
# aus dem Debian-Repository herunter.
# ============================================================================

# ============================================================================
# BASIS-PAKETE INSTALLIEREN
# ============================================================================

install_base_packages() {
    step_dialog "Pakete installieren" \
"Jetzt werden alle benötigten Pakete installiert." \
"FÜR SCHÜLER: Was sind Pakete?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Pakete sind vorgefertigte Software-Bündel. Statt Programme selbst
zu kompilieren, laden wir fertige Pakete aus dem Repository herunter.

Beispiele:
- btrfs-progs: Werkzeuge für das Btrfs-Dateisystem
- cryptsetup: Verschlüsselungswerkzeuge
- plymouth: Zeigt den Startbildschirm beim Booten"

    notify "Installiere Basis-Pakete..."

    # Paketliste erstellen
    cat <<'EOF' > ${target}/tmp/packages.txt
btrfsmaintenance
locales
adduser
passwd
sudo
tasksel
network-manager
binutils
console-setup
exim4-daemon-light
kpartx
mokutil
pigz
pkg-config
EOF

    # Firmware und System-Pakete
    cat <<'EOF' > ${target}/tmp/packages_firmware.txt
systemd
systemd-cryptsetup
systemd-timesyncd
systemd-ukify
sbsigntool
btrfs-progs
dosfstools
firmware-linux
atmel-firmware
bluez-firmware
dahdi-firmware-nonfree
firmware-amd-graphics
firmware-ath9k-htc
firmware-atheros
firmware-bnx2
firmware-bnx2x
firmware-brcm80211
firmware-carl9170
firmware-cavium
firmware-intel-misc
firmware-intel-sound
firmware-iwlwifi
firmware-libertas
firmware-misc-nonfree
firmware-myricom
firmware-netronome
firmware-netxen
firmware-qcom-soc
firmware-qlogic
firmware-realtek
firmware-ti-connectivity
firmware-zd1211
cryptsetup
lvm2
mdadm
plymouth-themes
polkitd
tpm2-tools
tpm-udev
EOF

    cat <<'EOF' > ${target}/tmp/run_packages.sh
#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt update
xargs apt install -y < /tmp/packages.txt
xargs apt install -y < /tmp/packages_firmware.txt
EOF

    chroot ${target}/ bash /tmp/run_packages.sh
    rm -f ${target}/tmp/run_packages.sh

    success "Basis-Pakete installiert"
}

# ============================================================================
# KDE PLASMA 6 INSTALLIEREN
# ============================================================================

install_kde_plasma() {
    notify "Installiere KDE Plasma 6 Desktop..."

    chroot ${target}/ apt install -y \
        task-kde-desktop \
        plasma-workspace-wayland \
        kde-l10n-de

    success "KDE Plasma 6 installiert"
}

# ============================================================================
# OFFLINE-PAKETE HERUNTERLADEN
# ============================================================================

download_offline_packages() {
    notify "Lade Pakete für Offline-Installation herunter..."

    cat <<'EOF' > ${target}/tmp/run_offline.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# Basis-Pakete für die Installation
apt install -y --download-only locales openssh-server flatpak

# System-Pakete
apt install -y --download-only systemd-boot dracut linux-image-amd64 popularity-contest

# NVIDIA-Treiber (optional)
apt install -y --download-only linux-headers-amd64 nvidia-driver nvidia-driver-libs:i386 || true

# Flatpak-Integration
apt install -y --download-only plasma-discover-backend-flatpak
EOF

    chroot ${target}/ bash /tmp/run_offline.sh
    rm -f ${target}/tmp/run_offline.sh

    success "Offline-Pakete heruntergeladen"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_packages() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 5: PAKETE INSTALLIEREN                      ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    install_base_packages
    install_kde_plasma
    download_offline_packages

    success "Alle Pakete installiert"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_packages
fi
