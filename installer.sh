#!/bin/bash

# ============================================================================
# MCI COACHING OS - Installer
# ============================================================================
# Eine deutsche Bildungs-Distribution für Schulen
# Basierend auf dem Opinionated Debian Installer (ODIN)
#
# Copyright (C) 2025 Meik Cierpka
# Original ODIN Copyright (C) 2022-2025 Robert T.
#
# Dieses Programm ist freie Software: Sie können es unter den Bedingungen
# der GNU General Public License, wie von der Free Software Foundation
# veröffentlicht, weitergeben und/oder modifizieren, entweder gemäß
# Version 3 der Lizenz oder (nach Ihrer Wahl) jeder späteren Version.
#
# Dieses Programm wird in der Hoffnung verbreitet, dass es nützlich sein
# wird, aber OHNE JEDE GEWÄHRLEISTUNG; sogar ohne die implizite
# Gewährleistung der MARKTFÄHIGKEIT oder EIGNUNG FÜR EINEN BESTIMMTEN ZWECK.
# Siehe die GNU General Public License für weitere Details.
#
# Sie sollten eine Kopie der GNU General Public License zusammen mit diesem
# Programm erhalten haben. Falls nicht, siehe <https://www.gnu.org/licenses/>.
#
# ============================================================================
# FÜR SCHÜLER: Was macht dieses Skript?
# ============================================================================
# Dieses Bash-Skript installiert MCI Coaching OS auf deinem Computer.
# Es führt folgende Schritte aus:
#   1. Festplatte vorbereiten (Partitionierung)
#   2. Dateisystem erstellen (Btrfs mit Verschlüsselung)
#   3. Debian Linux installieren
#   4. KDE Plasma Desktop einrichten
#   5. Lernprogramme und Tools installieren
#
# Wichtige Begriffe:
#   - Bash: Eine Kommandozeilen-Shell für Linux
#   - Partition: Ein Abschnitt auf der Festplatte
#   - LUKS: Linux-Verschlüsselung für Datenschutz
#   - Btrfs: Ein modernes Dateisystem mit Snapshot-Funktion
# ============================================================================

set -eo pipefail

# ============================================================================
# KONFIGURATION - Hier kannst du die Installation anpassen
# ============================================================================
# Diese Variablen steuern, wie MCI Coaching OS installiert wird.
# Im interaktiven Modus werden diese Werte als Standardwerte verwendet.
# ============================================================================

if [ -z "${NON_INTERACTIVE}" ]; then
# Bearbeite diese Werte für deine Installation:

# --- Zielgerät ---
# WICHTIG: Alle Daten auf diesem Gerät werden gelöscht!
DISK=/dev/vda

# --- Benutzer-Einstellungen ---
USERNAME=schueler                    # Dein Benutzername (nur Kleinbuchstaben)
USER_FULL_NAME="MCI Schüler"         # Dein vollständiger Name
USER_PASSWORD=MciCoaching2025!       # Dein Passwort (mind. 8 Zeichen)
ROOT_PASSWORD=MciAdmin2025!          # Administrator-Passwort

# --- Verschlüsselung (DSGVO-konform) ---
DISABLE_LUKS=false                   # false = Festplatte verschlüsseln (empfohlen)
LUKS_PASSWORD=MciLuks2025!           # Verschlüsselungs-Passwort
ENABLE_MOK_SIGNED_UKI=true           # Sichere Boot-Konfiguration
MOK_ENROLL_PASSWORD=MciMok2025!      # MOK-Registrierungspasswort
ENABLE_TPM=true                      # TPM für automatisches Entsperren

# --- System-Einstellungen ---
HOSTNAME=mci-workstation             # Computername im Netzwerk
SWAP_SIZE=2                          # Auslagerungsspeicher in GB
NVIDIA_PACKAGE=                      # NVIDIA-Treiber (leer = automatisch)
ENABLE_POPCON=false                  # Debian-Umfrage (DSGVO: aus)
ENABLE_FLATHUB=true                  # Flatpak-Apps aktivieren

# --- Deutsche Lokalisierung ---
LOCALE=de_DE.UTF-8                   # Deutsche Sprache
TIMEZONE=Europe/Berlin               # Deutsche Zeitzone
KEYMAP=de                            # Deutsche Tastatur (QWERTZ)

# --- Optionale Einstellungen ---
SSH_PUBLIC_KEY=                      # SSH-Schlüssel für Fernzugriff
AFTER_INSTALLED_CMD=                 # Befehl nach Installation

# --- Bildungseinstellungen ---
# shellcheck disable=SC2034  # SCHOOL_NAME wird extern/zukünftig verwendet
SCHOOL_NAME=""                       # Name der Schule (optional)
ENABLE_LEARNING_UNITS=true           # Lerneinheiten installieren

# ============================================================================
# Banner anzeigen
# ============================================================================
echo ""
echo -e "\033[34m╔═══════════════════════════════════════════════════════════════╗\033[0m"
echo -e "\033[34m║\033[0m      \033[1;32m MCI COACHING OS \033[0m- Deutsche Bildungs-Distribution       \033[34m║\033[0m"
echo -e "\033[34m║\033[0m             Basierend auf Debian Testing + KDE Plasma 6        \033[34m║\033[0m"
echo -e "\033[34m╚═══════════════════════════════════════════════════════════════╝\033[0m"
echo ""
echo -e "\033[33m⚠  WARNUNG: Die gesamte Festplatte wird überschrieben!\033[0m"
echo ""
echo -e "\033[32mDrücke Enter bei grünen Eingabeaufforderungen\033[0m"
fi

function notify () {
    if [ -z "${NON_INTERACTIVE}" ]; then
      echo -en "\033[32m$*\033[0m> "
      read -r
    else
      echo "$*"
    fi
}

# ============================================================================
# DEBIAN-VERSION UND SYSTEM-EINSTELLUNGEN
# ============================================================================
# MCI Coaching OS basiert auf Debian Testing (Rolling Release).
# Testing enthält immer die aktuellste Software inkl. KDE Plasma 6.
# Guter Kompromiss zwischen aktuell und stabil für Bildungszwecke.
# ============================================================================

DEBIAN_VERSION=testing               # Debian Testing für aktuellste Software

# Diese Option nicht auf einem Live-System aktivieren
SHARE_APT_ARCHIVE=false
FSFLAGS="compress=zstd:1"
DEBIAN_FRONTEND=noninteractive
export DEBIAN_FRONTEND

if [ "$(id -u)" -ne 0 ]; then
    echo 'This script must be run by root' >&2
    exit 1
fi

if [ -z "${DISK}" ]; then
    echo "DISK variable is missing" >&2
    exit 2
fi

if [ "${DISABLE_LUKS}" != "true" ]; then
  if [ -z "${LUKS_PASSWORD}" ]; then
      echo "LUKS_PASSWORD variable is missing" >&2
      exit 3
  fi
fi

if [ -z "${NON_INTERACTIVE}" ]; then
    notify install required packages
    apt update -y 
    apt install -y cryptsetup debootstrap uuid-runtime btrfs-progs dosfstools pv systemd-repart mokutil tpm2-tools
fi

KEYFILE=luks.key
if [ ! -f ${KEYFILE} ]; then
  dd if=/dev/random of=${KEYFILE} bs=512 count=1
  chmod 600 ${KEYFILE}
fi
if [ ! -f efi-part.uuid ]; then
    uuidgen > efi-part.uuid
fi
if [ ! -f main-part.uuid ]; then
    uuidgen > main-part.uuid
fi

efi_part_uuid=$(cat efi-part.uuid)
main_part_uuid=$(cat main-part.uuid)
efi_partition=/dev/disk/by-partuuid/${efi_part_uuid}
main_partition=/dev/disk/by-partuuid/${main_part_uuid}
top_level_mount=/mnt/top_level_mount
target=/target
kernel_params="rw quiet rootfstype=btrfs rootflags=${FSFLAGS},subvol=@ rd.auto=1 splash"
if [ "${DISABLE_LUKS}" != "true" ]; then
  kernel_params="rd.luks.options=tpm2-device=auto ${kernel_params}"
  luks_device_name=root
  root_device=/dev/mapper/${luks_device_name}
else
  root_device=${main_partition}
fi

notify setting up partitions on ${DISK}
rm -rf repart.d
mkdir -p repart.d
cat <<EOF > repart.d/01_efi.conf
[Partition]
Type=esp
UUID=${efi_part_uuid}
SizeMinBytes=1024M
SizeMaxBytes=1024M
Format=vfat
EOF

cat <<EOF > repart.d/02_root.conf
[Partition]
Type=root
Label=Debian
UUID=${main_part_uuid}
Format=btrfs
MakeDirectories=/@home
Subvolumes=/@home
EOF

if [ "${DISABLE_LUKS}" == "true" ]; then
  echo "Encrypt=off" >> repart.d/02_root.conf
elif [ "${ENABLE_TPM}" == "true" ]; then
  echo "Encrypt=key-file+tpm2" >> repart.d/02_root.conf
else
  echo "Encrypt=key-file" >> repart.d/02_root.conf
fi

if [ ! -f disk_wiped.txt ]; then
  wipefs --all ${DISK}
  touch disk_wiped.txt
fi

# sector-size: see https://github.com/systemd/systemd/issues/37801
# remove with systemd 258
# tpm2-pcrs= If we are enrolling MOK, PCRs would reset anyway. If SB is disabled, we want to allow enabling it.
# tpm2-pcrlock= XXX: wtf is pcrlock?
systemd-repart --sector-size=512 --empty=allow --no-pager --definitions=repart.d --dry-run=no ${DISK} \
  --key-file=${KEYFILE} --tpm2-device=auto --tpm2-pcrs= --tpm2-pcrlock=

function wait_for_file {
    filename="$1"
    while [ ! -e $filename ]
    do
        echo waiting for $filename to be created
        sleep 3
    done
}

wait_for_file ${main_partition}

if [ "${DISABLE_LUKS}" != "true" ]; then
  notify setup luks password on ${main_partition}
  echo -n "${LUKS_PASSWORD}" > /tmp/passwd
  cryptsetup --key-file=luks.key luksAddKey "${main_partition}" /tmp/passwd
  rm -f /tmp/passwd
  cryptsetup luksUUID "${main_partition}" > luks.uuid
  # shellcheck disable=SC2034  # root_uuid für Debugging/Logging vorgehalten
  root_uuid=$(cat luks.uuid)
  if [ ! -e ${root_device} ]; then
      notify open luks on root
      cryptsetup luksOpen ${main_partition} ${luks_device_name} --key-file $KEYFILE
  fi
fi

btrfs_uuid=$(lsblk -no UUID ${root_device})

if mountpoint -q "${top_level_mount}" ; then
    echo top-level subvolume already mounted on ${top_level_mount}
else
    notify mount top-level subvolume on ${top_level_mount}
    mkdir -p ${top_level_mount}
    mount ${root_device} ${top_level_mount} -o rw,${FSFLAGS},subvolid=5,skip_balance
fi

if [ -e /root/btrfs1/mci_coaching_os_bootstrap ]; then
    if [ ! -f base_image_copied.txt ]; then
        notify send installer bootrstrap data - see nr of bytes transferred
        btrfs send --compressed-data /root/btrfs1/mci_coaching_os_bootstrap | pv -nb | btrfs receive ${top_level_mount}
        (cd ${top_level_mount}; btrfs subvolume snapshot mci_coaching_os_bootstrap @; btrfs subvolume delete mci_coaching_os_bootstrap)
        touch base_image_copied.txt
    fi
elif [ ! -e ${top_level_mount}/@ ]; then
  notify create @ subvolume on ${top_level_mount}
  btrfs subvolume create ${top_level_mount}/@
else
  notify the @ subvolume already created
fi

if [ ! -e ${top_level_mount}/@swap ]; then
    if [ ${SWAP_SIZE} -gt 0 ]; then
        notify create @swap subvolume for swap file on ${top_level_mount}
        btrfs subvolume create ${top_level_mount}/@swap
        chmod 700 ${top_level_mount}/@swap
    fi
fi

if mountpoint -q "${target}" ; then
    echo root subvolume already mounted on ${target}
else
    notify mount root and home subvolume on ${target}
    mkdir -p ${target}
    mount ${root_device} ${target} -o ${FSFLAGS},subvol=@
    mkdir -p ${target}/home
    mount ${root_device} ${target}/home -o ${FSFLAGS},subvol=@home
    if [ ${SWAP_SIZE} -gt 0 ]; then
        notify mount swap subvolume on ${target}
        mkdir -p ${target}/swap
        mount ${root_device} ${target}/swap -o noatime,subvol=@swap
    fi
fi

if [ ${SWAP_SIZE} -gt 0 ]; then
    if [ ! -e ${target}/swap/swapfile ]; then
      notify make swap file at ${target}/swap/swapfile
      btrfs filesystem mkswapfile --size ${SWAP_SIZE}G ${target}/swap/swapfile
    fi
    if ! grep -qs "${target}/swap/swapfile" /proc/swaps ; then
      notify enable swap file ${target}/swap/swapfile
      swapon ${target}/swap/swapfile
    fi
    swapfile_offset=$(btrfs inspect-internal map-swapfile -r ${target}/swap/swapfile)
    kernel_params="${kernel_params} resume=${root_device} resume_offset=${swapfile_offset}"
fi

if [ ! -f ${target}/etc/debian_version ]; then
    notify install debian on ${target}
    debootstrap ${DEBIAN_VERSION} ${target} http://deb.debian.org/debian
fi

if mountpoint -q "${target}/proc" ; then
    echo bind mounts already set up on ${target}
else
    notify bind mount dev, proc, sys, run on ${target}
    mount -t proc none ${target}/proc
    mount --make-rslave --rbind /sys ${target}/sys
    mount --make-rslave --rbind /dev ${target}/dev
    mount --make-rslave --rbind /run ${target}/run
    mount --bind /etc/resolv.conf ${target}/etc/resolv.conf
fi

if mountpoint -q "${target}/boot/efi" ; then
    echo efi esp partition ${efi_partition} already mounted on ${target}/boot/efi
else
    notify mount esp partition ${efi_partition} on ${target}/boot/efi
    mkdir -p ${target}/boot/efi
    mount ${efi_partition} ${target}/boot/efi -o umask=077
fi

# ============================================================================
# SYSTEMKONFIGURATION: Sprache, Zeitzone, Hostname, Passwörter
# ============================================================================
# systemd-firstboot konfiguriert die grundlegenden Systemeinstellungen:
#   - locale: Spracheinstellung (de_DE.UTF-8 für Deutsch)
#   - keymap: Tastaturlayout (de für QWERTZ)
#   - timezone: Zeitzone (Europe/Berlin für Deutschland)
#   - hostname: Computername im Netzwerk
# ============================================================================
notify "Konfiguriere Systemeinstellungen (Sprache: Deutsch, Zeitzone: ${TIMEZONE})..."
systemd-firstboot --root=${target} --locale=${LOCALE} --keymap=${KEYMAP:-de} --timezone=${TIMEZONE} \
  --hostname=${HOSTNAME} --root-password=${ROOT_PASSWORD} --kernel-command-line="${kernel_params}" \
  --force

# Hostname in /etc/hosts eintragen für lokale Namensauflösung
echo "127.0.1.1 ${HOSTNAME}" >> ${target}/etc/hosts

# Deutsche und englische Locale generieren (Deutsch als Standard)
# Dies ermöglicht auch englischsprachige Programme korrekt anzuzeigen
echo "locales locales/locales_to_be_generated multiselect de_DE.UTF-8 UTF-8, en_US.UTF-8 UTF-8" | chroot ${target}/ debconf-set-selections
echo "locales locales/default_environment_locale select de_DE.UTF-8" | chroot ${target}/ debconf-set-selections

notify setup fstab
mkdir -p ${target}/root/btrfs1
cat <<EOF > ${target}/etc/fstab
UUID=${btrfs_uuid} / btrfs defaults,subvol=@,${FSFLAGS} 0 1
UUID=${btrfs_uuid} /home btrfs defaults,subvol=@home,${FSFLAGS} 0 1
UUID=${btrfs_uuid} /root/btrfs1 btrfs defaults,subvolid=5,${FSFLAGS} 0 1
PARTUUID=${efi_part_uuid} /boot/efi vfat defaults,umask=077 0 2
EOF

if [ ${SWAP_SIZE} -gt 0 ]; then
cat <<EOF >> ${target}/etc/fstab
UUID=${btrfs_uuid} /swap btrfs defaults,subvol=@swap,noatime,${FSFLAGS} 0 0
/swap/swapfile none swap defaults 0 0
EOF
fi

# ============================================================================
# APT SOURCES LIST FÜR DEBIAN TESTING (Rolling Release)
# ============================================================================
# Debian Testing enthält immer die aktuellste Software inkl. KDE Plasma 6.
# Neue Pakete kommen nach 2-10 Tagen Testzeit aus Unstable.
#
# FÜR SCHÜLER: Was sind diese Repositories?
# - testing: Hauptrepository mit aktuellsten Paketen
# - testing-updates: Dringende Updates
# - testing-security: Sicherheitsupdates
# ============================================================================
notify setup sources list
rm -f ${target}/etc/apt/sources.list
mkdir -p ${target}/etc/apt/sources.list.d

# Klassisches sources.list Format für Debian Testing (Rolling Release)
cat <<EOF > ${target}/etc/apt/sources.list
# ============================================================================
# MCI Coaching OS - Debian Testing (Rolling Release)
# ============================================================================
# Generiert am: $(date +%Y-%m-%d)
# Debian Testing - Immer aktuell mit neuester Software
# ============================================================================

# Haupt-Repository
deb https://deb.debian.org/debian/ testing contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian/ testing contrib main non-free non-free-firmware

# Updates
deb https://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware
# deb-src https://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware

# Sicherheitsupdates
deb https://deb.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
# deb-src https://security.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
EOF

# Alte .sources Dateien entfernen falls vorhanden
rm -f ${target}/etc/apt/sources.list.d/debian.sources
rm -f ${target}/etc/apt/sources.list.d/debian-backports.sources

if [ "$SHARE_APT_ARCHIVE" = true ] ; then
    mkdir -p ${target}/var/cache/apt/archives
    if mountpoint -q "${target}/var/cache/apt/archives" ; then
        echo apt cache directory already bind mounted on target
    else
        notify bind mounting apt cache directory to target
        mount /var/cache/apt/archives ${target}/var/cache/apt/archives -o bind
    fi
fi

notify enable 32bit
chroot ${target}/ dpkg --add-architecture i386

if [ ! -z "${USERNAME}" ]; then
    if grep -qs "^${USERNAME}:" ${target}/etc/shadow ; then
        echo ${USERNAME} user already set up
    else
        notify set up ${USERNAME} user
        chroot ${target}/ bash -c "adduser ${USERNAME} --disabled-password --gecos '${USER_FULL_NAME}'"
        chroot ${target}/ bash -c "adduser ${USERNAME} sudo"
        if [ ! -z "${USER_PASSWORD}" ]; then
            echo "${USERNAME}:${USER_PASSWORD}" > ${target}/tmp/passwd
            chroot ${target}/ bash -c "chpasswd < /tmp/passwd"
            rm -f ${target}/tmp/passwd
        fi
    fi
fi

if [ ! -z "${NVIDIA_PACKAGE}" ]; then
  # TODO the debian page says to do this instead:
  # echo "options nvidia-drm modeset=1" >> /etc/modprobe.d/nvidia-options.conf
  kernel_params="${kernel_params} nvidia-drm.modeset=1"
fi

notify configuring dracut and kernel command line
mkdir -p ${target}/etc/dracut.conf.d
cat <<EOF > ${target}/etc/dracut.conf.d/89-btrfs.conf
add_dracutmodules+=" systemd btrfs "
EOF
if [ "${DISABLE_LUKS}" != "true" ]; then
cat <<EOF > ${target}/etc/dracut.conf.d/90-luks.conf
add_dracutmodules+=" crypt tpm2-tss "
EOF
fi

if [ "${ENABLE_MOK_SIGNED_UKI}" == "true" ]; then
cat <<EOF > ${target}/etc/kernel/install.conf
layout=uki
uki_generator=ukify
initrd_generator=dracut
EOF
cat <<EOF > ${target}/etc/kernel/uki.conf
[UKI]
Cmdline=@/etc/kernel/cmdline
SecureBootCertificate=/etc/kernel/mok.cert.pem
SecureBootPrivateKey=/etc/kernel/mok.priv.pem
EOF
fi # ENABLE_MOK_SIGNED_UKI

notify install required packages on ${target}
if [ -z "${NON_INTERACTIVE}" ]; then
    chroot ${target}/ apt update -y
fi
cat <<EOF > ${target}/tmp/run1.sh
#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
apt install -y locales tasksel network-manager sudo
# Bei Debian Testing sind alle Pakete aktuell verfügbar - keine Backports nötig
apt install -y systemd shim-signed systemd-boot systemd-boot-efi-amd64-signed systemd-ukify sbsigntool dracut btrfs-progs cryptsetup tpm2-tools tpm-udev

# Workaround: https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1095646
ln -s /dev/null /etc/kernel/install.d/50-dracut.install
EOF
chroot ${target}/ sh /tmp/run1.sh

if [ "${ENABLE_MOK_SIGNED_UKI}" == "true" ]; then
  mokutil "--generate-hash=${MOK_ENROLL_PASSWORD}" > ${target}/tmp/mok.key
cat <<EOF > ${target}/tmp/run1.sh
#!/bin/bash
# generate cert and key in pem format in /etc/kernel/mok.*.pem
ukify genkey --config /etc/kernel/uki.conf

# convert to der format
openssl x509 -in /etc/kernel/mok.cert.pem -out /etc/kernel/mok.cert.der -outform der
openssl rsa -in /etc/kernel/mok.priv.pem -out /etc/kernel/mok.priv.der -outform der

# symlink for DKMS
mkdir -p /var/lib/dkms
ln -s /etc/kernel/mok.priv.pem /var/lib/dkms/mok.key
ln -s /etc/kernel/mok.cert.der /var/lib/dkms/mok.pub

# symlink in "ubuntu" de-facto standard directory
mkdir -p /var/lib/shim-signed/mok
ln -s /etc/kernel/mok.cert.der /var/lib/shim-signed/mok/MOK-Kernel.der
ln -s /etc/kernel/mok.cert.pem /var/lib/shim-signed/mok/MOK-Kernel.pem
ln -s /etc/kernel/mok.priv.der /var/lib/shim-signed/mok/MOK-Kernel.priv

# XXX: Failed to get Subject Key ID
mokutil --import /etc/kernel/mok.cert.der --hash-file /tmp/mok.key
EOF
chroot ${target}/ sh /tmp/run1.sh
rm -f ${target}/tmp/mok.key
fi # ENABLE_MOK_SIGNED_UKI

notify install kernel and firmware on ${target}
cat <<EOF > ${target}/tmp/packages.txt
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
pigz
pkg-config
EOF
# Hinweis: Diese Datei heißt historisch "packages_backports.txt", aber bei
# Debian Testing werden diese Pakete aus dem normalen Repository installiert.
# Die Datei enthält Pakete, die bei Debian Stable aus Backports kommen würden.
cat <<EOF > ${target}/tmp/packages_backports.txt
linux-image-amd64
systemd
systemd-cryptsetup
systemd-timesyncd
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
dracut
lvm2
mdadm
plymouth-themes
polkitd
tpm2-tools
tpm-udev
EOF
cat <<EOF > ${target}/tmp/run2.sh
#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
xargs apt install -y < /tmp/packages.txt
# Bei Debian Testing: Pakete direkt installieren (keine Backports)
apt install -y dracut initramfs-tools- initramfs-tools-core- initramfs-tools-bin- \
  busybox- klibc-utils- libklibc-
xargs apt install -y < /tmp/packages_backports.txt
systemctl disable systemd-networkd.service  # kämpft mit NetworkManager
systemctl disable systemd-networkd.socket
systemctl disable systemd-networkd-wait-online.service
EOF
chroot ${target}/ bash /tmp/run2.sh

if [ "$ENABLE_POPCON" = true ] ; then
  notify enabling popularity-contest
  cat <<EOF > ${target}/tmp/run3.sh
#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
echo "popularity-contest      popularity-contest/participate  boolean true" | debconf-set-selections
apt install -y popularity-contest
EOF
  chroot ${target}/ bash /tmp/run3.sh
fi

if [ ! -z "${SSH_PUBLIC_KEY}" ]; then
    notify adding ssh public key to user and root authorized_keys file
    mkdir -p ${target}/root/.ssh
    chmod 700 ${target}/root/.ssh
    echo "${SSH_PUBLIC_KEY}" > ${target}/root/.ssh/authorized_keys
    chmod 600 ${target}/root/.ssh/authorized_keys

    if [ ! -z "${USERNAME}" ]; then
        mkdir -p ${target}/home/${USERNAME}/.ssh
        chmod 700 ${target}/home/${USERNAME}/.ssh
        echo "${SSH_PUBLIC_KEY}" > ${target}/home/${USERNAME}/.ssh/authorized_keys
        chmod 600 ${target}/home/${USERNAME}/.ssh/authorized_keys
        chroot ${target}/ chown -R ${USERNAME} /home/${USERNAME}/.ssh
    fi

    notify installing openssh-server
    chroot ${target}/ apt install -y openssh-server
fi

# ============================================================================
# KDE PLASMA 6 DESKTOP-INSTALLATION
# ============================================================================
# MCI Coaching OS verwendet ausschließlich KDE Plasma 6 als Desktop-Umgebung.
# KDE bietet eine moderne, anpassbare Oberfläche ideal für Bildungszwecke.
#
# Was wird installiert:
#   - task-kde-desktop: Vollständiger KDE Desktop mit allen Anwendungen
#   - plasma-workspace-wayland: Moderne Wayland-Unterstützung für bessere
#     Grafik und Sicherheit
#   - kde-l10n-de: Deutsche Übersetzungen für KDE
# ============================================================================
notify "Installiere KDE Plasma 6 Desktop-Umgebung..."
chroot ${target}/ apt install -y task-kde-desktop plasma-workspace-wayland kde-l10n-de

# ============================================================================
# FLATPAK UND FLATHUB AKTIVIEREN
# ============================================================================
# Flatpak ist ein universelles Paketformat für Linux-Anwendungen.
# Flathub ist der größte App-Store für Flatpak-Anwendungen.
#
# Vorteile für Schüler:
#   - Einfache Installation von zusätzlicher Software
#   - Sandbox-Sicherheit (Apps laufen isoliert)
#   - Immer aktuelle Versionen
# ============================================================================
if [ "${ENABLE_FLATHUB}" = true ] ; then
  notify "Aktiviere Flatpak und Flathub App-Store..."
  cat <<EOF > ${target}/tmp/run4.sh
#!/bin/bash
set -e

export DEBIAN_FRONTEND=noninteractive
apt install -y flatpak

# Flathub Repository hinzufügen - der größte Flatpak App-Store
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# KDE Discover Integration für grafische App-Installation
apt install -y plasma-discover-backend-flatpak
EOF
  chroot ${target}/ bash /tmp/run4.sh
  rm ${target}/tmp/run4.sh
fi

# ============================================================================
# BILDUNGSPAKETE UND LERNEINHEITEN
# ============================================================================
# MCI Coaching OS enthält vorinstallierte Software für den Informatikunterricht.
# Diese Pakete ermöglichen das Lernen von Programmierung, Datenbanken, etc.
# ============================================================================
if [ "${ENABLE_LEARNING_UNITS}" = true ] || [ "${ENABLE_LEARNING_UNITS}" = "true" ] ; then
  notify "Installiere Bildungspakete und Lerneinheiten..."
  cat <<EOF > ${target}/tmp/run_education.sh
#!/bin/bash
set -e

export DEBIAN_FRONTEND=noninteractive

# ============================================================================
# PROGRAMMIERUNG
# ============================================================================
# Python: Die beliebteste Programmiersprache für Anfänger
apt install -y python3 python3-pip python3-venv

# IDLE: Python-Entwicklungsumgebung für Einsteiger
apt install -y idle

# Geany: Leichtgewichtiger Editor für mehrere Sprachen
apt install -y geany

# ============================================================================
# DATENBANKEN
# ============================================================================
# SQLite: Einfache Datenbank für Lernzwecke
apt install -y sqlite3

# DB Browser for SQLite: Grafische Oberfläche
apt install -y sqlitebrowser || true

# ============================================================================
# OFFICE & PRODUKTIVITÄT
# ============================================================================
# LibreOffice mit deutschen Sprachpaketen
apt install -y libreoffice libreoffice-l10n-de libreoffice-help-de

# ============================================================================
# BILDBEARBEITUNG
# ============================================================================
apt install -y gimp inkscape || true

# ============================================================================
# MATHEMATIK & NATURWISSENSCHAFTEN
# ============================================================================
apt install -y kalzium || true

# ============================================================================
# TERMINAL-WERKZEUGE
# ============================================================================
# htop: Besserer Taskmanager für Terminal
apt install -y htop

# tree: Verzeichnisstruktur anzeigen
apt install -y tree

# nano: Einfacher Texteditor
apt install -y nano

# curl: HTTP-Anfragen im Terminal
apt install -y curl

EOF
  chroot ${target}/ bash /tmp/run_education.sh || true
  rm -f ${target}/tmp/run_education.sh

  # Lerneinheiten kopieren
  notify "Kopiere MCI Coaching OS Lerneinheiten..."
  mkdir -p ${target}/usr/share/mci-coaching-os/lerneinheiten
  if [ -d "/usr/share/mci-coaching-os/lerneinheiten" ]; then
    cp -r /usr/share/mci-coaching-os/lerneinheiten/* ${target}/usr/share/mci-coaching-os/lerneinheiten/
  fi

  # Desktop-Verknüpfung für Lerneinheiten (optional)
  mkdir -p ${target}/etc/skel/Desktop
  cat <<EOF > ${target}/etc/skel/Desktop/lerneinheiten.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=MCI Lerneinheiten
Name[de]=MCI Lerneinheiten
Comment=Lernmaterialien für Informatik
Comment[de]=Lernmaterialien für Informatik
Exec=dolphin /usr/share/mci-coaching-os/lerneinheiten
Icon=folder-documents
Terminal=false
Categories=Education;
EOF
  chmod +x ${target}/etc/skel/Desktop/lerneinheiten.desktop
fi

if [ ! -z "${NVIDIA_PACKAGE}" ]; then
  notify installing ${NVIDIA_PACKAGE}
  # Dracut-Workaround für NVIDIA-Konfigurationsdateien
  cat <<EOF > ${target}/etc/dracut.conf.d/10-nvidia.conf
install_items+=" /etc/modprobe.d/nvidia-blacklists-nouveau.conf /etc/modprobe.d/nvidia.conf /etc/modprobe.d/nvidia-options.conf "
EOF
  # Bei Debian Testing: NVIDIA-Treiber direkt installieren
  chroot ${target}/ apt install -y "${NVIDIA_PACKAGE}" nvidia-driver-libs:i386 linux-headers-amd64
fi

# ============================================================================
# SICHERHEITSHÄRTUNG (DSGVO-konform)
# ============================================================================
# MCI Coaching OS implementiert grundlegende Sicherheitsmaßnahmen:
# 1. Firewall (ufw) - blockiert unerwünschte Verbindungen
# 2. Automatische Sicherheitsupdates - hält das System aktuell
# 3. Fail2Ban (optional) - schützt vor Brute-Force-Angriffen
#
# FÜR SCHÜLER: Warum ist Sicherheit wichtig?
# - Schutz persönlicher Daten (Passwörter, Dokumente)
# - Verhinderung von Malware und Viren
# - Einhaltung der DSGVO (Datenschutz-Grundverordnung)
# ============================================================================
notify "Konfiguriere Sicherheitseinstellungen..."

cat <<EOF > ${target}/tmp/run_security.sh
#!/bin/bash
set -e

export DEBIAN_FRONTEND=noninteractive

# ============================================================================
# FIREWALL (UFW - Uncomplicated Firewall)
# ============================================================================
# Die Firewall kontrolliert, welche Netzwerkverbindungen erlaubt sind.
# Standardeinstellung: Alles eingehende blockieren, ausgehende erlauben
# ============================================================================
apt install -y ufw

# Standardregeln setzen
ufw default deny incoming
ufw default allow outgoing

# SSH erlauben (falls SSH_PUBLIC_KEY gesetzt wurde)
# ufw allow ssh

# Firewall aktivieren (ohne interaktive Nachfrage)
echo "y" | ufw enable

# ============================================================================
# AUTOMATISCHE SICHERHEITSUPDATES
# ============================================================================
# unattended-upgrades installiert automatisch kritische Updates.
# So bleibt das System auch ohne Nutzer-Eingriff sicher.
# ============================================================================
apt install -y unattended-upgrades apt-listchanges

# Konfiguration für automatische Updates
cat > /etc/apt/apt.conf.d/20auto-upgrades <<UPGRADES
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
UPGRADES

# Nur Sicherheitsupdates automatisch installieren
cat > /etc/apt/apt.conf.d/50unattended-upgrades <<UPGRADES
Unattended-Upgrade::Allowed-Origins {
    "\${distro_id}:\${distro_codename}";
    "\${distro_id}:\${distro_codename}-security";
    "\${distro_id}:\${distro_codename}-updates";
};
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
UPGRADES

EOF

chroot ${target}/ bash /tmp/run_security.sh || true
rm -f ${target}/tmp/run_security.sh

notify cleaning up
chroot ${target}/ apt autoremove -y

notify umounting all filesystems
if [ ${SWAP_SIZE} -gt 0 ]; then
    swapoff ${target}/swap/swapfile
fi
umount -R ${target}
umount -R ${top_level_mount}

if [ "${DISABLE_LUKS}" != "true" ]; then
  notify closing luks
  cryptsetup luksClose ${luks_device_name} || true
fi

notify INSTALLATION FINISHED

if [ ! -z "${AFTER_INSTALLED_CMD}" ]; then
  notify running ${AFTER_INSTALLED_CMD}
  sh -c "${AFTER_INSTALLED_CMD}"
fi
