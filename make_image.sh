#!/bin/bash

# ============================================================================
# MCI COACHING OS - Image Builder
# ============================================================================
# Dieses Skript erstellt ein bootfähiges MCI Coaching OS Image.
# Das Image kann auf USB-Sticks geschrieben werden, um Computer zu installieren.
#
# Copyright (C) 2025 Meik Cierpka
# Original ODIN Copyright (C) 2022-2025 Robert T.
#
# Dieses Programm ist freie Software unter der GNU General Public License v3.
# Siehe <https://www.gnu.org/licenses/> für Details.
#
# ============================================================================
# FÜR SCHÜLER: Was macht dieses Skript?
# ============================================================================
# Der Image Builder erstellt eine "Installations-CD" (als Datei):
#   1. Erstellt zwei Partitionen auf einem Datenträger
#   2. Installiert ein minimales Debian-System (debootstrap)
#   3. Fügt KDE Plasma Desktop hinzu
#   4. Kopiert den Installer und die Lernmaterialien
#   5. Macht das Image bootfähig (EFI)
#
# Das fertige Image kann dann mit dd oder Etcher auf einen USB-Stick
# geschrieben werden, um andere Computer zu installieren.
# ============================================================================

set -euo pipefail

# ============================================================================
# MODUS-SYSTEM (MCI_MODE)
# ============================================================================
# MCI Coaching OS unterstützt drei Modi:
#   - beginner: Ausführliche Erklärungen für Schüler (Standard)
#   - admin: Minimale Ausgabe für erfahrene Nutzer
#   - auto: Vollautomatisch ohne Interaktion (CI/CD)
#
# Verwendung:
#   MCI_MODE=beginner ./make_image.sh    # Anfängermodus (Standard)
#   MCI_MODE=admin ./make_image.sh       # Admin-Modus
#   MCI_MODE=auto ./make_image.sh        # Automatisch
#   MCI_AUTO_BUILD=1 ./make_image.sh     # Rückwärtskompatibel
# ============================================================================

# Rückwärtskompatibilität: MCI_AUTO_BUILD → MCI_MODE=auto
MCI_AUTO_BUILD="${MCI_AUTO_BUILD:-0}"
if [ "$MCI_AUTO_BUILD" = "1" ]; then
    MCI_MODE="${MCI_MODE:-auto}"
fi

# Standard-Modus: beginner (mit Menü)
MCI_MODE="${MCI_MODE:-beginner}"
export MCI_MODE

# Bibliotheken laden (falls vorhanden)
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
if [ -f "${SCRIPT_DIR}/scripts/lib/common.sh" ]; then
    source "${SCRIPT_DIR}/scripts/lib/common.sh"
fi
if [ -f "${SCRIPT_DIR}/scripts/lib/beginner_mode.sh" ]; then
    source "${SCRIPT_DIR}/scripts/lib/beginner_mode.sh"
fi

# Hilfsfunktionen für Modus-Prüfung (Fallback falls common.sh nicht geladen)
is_auto_mode() {
    [ "${MCI_MODE}" = "auto" ] || [ "$MCI_AUTO_BUILD" = "1" ]
}

is_beginner_mode() {
    [ "${MCI_MODE}" = "beginner" ]
}

# ============================================================================
# KONFIGURATION - Passe diese Werte für dein Image an
# ============================================================================

# Zielgerät für das Image (ACHTUNG: Wird komplett überschrieben!)
# Kann auch per Umgebungsvariable gesetzt werden: DISK=/dev/loop0
DISK="${DISK:-/dev/vdb}"

# ============================================================================
# SICHERHEIT: DISK-VALIDIERUNG
# ============================================================================
# FÜR SCHÜLER: Warum validieren wir den Geräte-Pfad?
# Ein Angreifer könnte versuchen, gefährliche Pfade wie "/etc/passwd" oder
# Befehle wie "/dev/sda; rm -rf /" einzuschleusen. Durch strenge Validierung
# stellen wir sicher, dass nur echte Festplatten-Pfade akzeptiert werden.
# ============================================================================
validate_disk() {
    local disk="$1"

    # Erlaubte Geräte-Pfade: /dev/sd*, /dev/nvme*, /dev/vd*, /dev/loop*
    # shellcheck disable=SC2140
    if [[ ! "$disk" =~ ^/dev/(sd[a-z]+|nvme[0-9]+n[0-9]+|vd[a-z]+|loop[0-9]+)$ ]]; then
        echo "════════════════════════════════════════════════════════════════"
        echo "FEHLER: Ungültiger Geräte-Pfad: $disk"
        echo "════════════════════════════════════════════════════════════════"
        echo ""
        echo "Erlaubte Formate:"
        echo "  /dev/sda, /dev/sdb, ...      (SATA/SAS-Festplatten)"
        echo "  /dev/nvme0n1, /dev/nvme1n1   (NVMe-SSDs)"
        echo "  /dev/vda, /dev/vdb, ...      (Virtuelle Festplatten)"
        echo "  /dev/loop0, /dev/loop1, ...  (Loop-Devices für Tests)"
        echo ""
        echo "Beispiel: DISK=/dev/sda ./make_image.sh"
        echo ""
        exit 1
    fi

    # Prüfen ob das Gerät existiert (nur Warnung, kein Abbruch - für Loop-Devices)
    if [[ ! -e "$disk" ]]; then
        echo "════════════════════════════════════════════════════════════════"
        echo "WARNUNG: Gerät existiert nicht: $disk"
        echo "════════════════════════════════════════════════════════════════"
        echo ""
        echo "Das Gerät wird möglicherweise noch erstellt (Loop-Device)."
        echo "Falls das Gerät tatsächlich nicht existiert, wird der Build fehlschlagen."
        echo ""
    fi

    echo "✓ Zielgerät validiert: $disk"
}

# Validierung sofort durchführen
validate_disk "${DISK}"

# Benutzername für das Live-System
USERNAME=live

# Debian-Version: "testing" (Rolling Release) für aktuellste Software
# Testing enthält immer das neueste KDE Plasma 6
DEBIAN_VERSION=testing

# Dateisystem-Optionen: zstd-Komprimierung für kleinere Images
FSFLAGS="compress=zstd:15"

# Cache-Verzeichnis für Bootstrap-Image (beschleunigt wiederholte Builds)
BOOTSTRAP_IMAGE=/var/cache/mci-coaching-os/bootstrap.btrfs

target=/target
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# ============================================================================
# WHIPTAIL-HILFSFUNKTIONEN
# ============================================================================
# Diese Funktionen zeigen interaktive Dialoge mit Erklärungen für Schüler.
# Whiptail ist ein Programm für Text-basierte Dialoge im Terminal.
# ============================================================================

# Prüfen ob whiptail verfügbar ist und nicht im Auto-Modus
USE_WHIPTAIL=true
if ! command -v whiptail &> /dev/null; then
    USE_WHIPTAIL=false
fi
# Im automatischen Modus keine Whiptail-Dialoge verwenden
if is_auto_mode; then
    USE_WHIPTAIL=false
    echo ">>> Automatischer Build-Modus aktiviert (MCI_MODE=${MCI_MODE})"
else
    echo ">>> Modus: ${MCI_MODE}"
fi

# Funktion: Zeigt einen Informations-Dialog mit OK-Button
# Parameter: $1 = Titel, $2 = Nachricht
function info_dialog() {
    local title="$1"
    local message="$2"
    if [ "$USE_WHIPTAIL" = true ]; then
        whiptail --title "$title" --msgbox "$message" 16 70
    else
        echo "=== $title ==="
        echo "$message"
        echo ""
    fi
}

# Funktion: Zeigt einen Ja/Nein-Dialog und gibt 0 (Ja) oder 1 (Nein) zurück
# Parameter: $1 = Titel, $2 = Frage
function yesno_dialog() {
    local title="$1"
    local question="$2"
    # Im Auto-Modus automatisch "Ja" zurückgeben
    if is_auto_mode; then
        echo "=== $title ==="
        echo "$question"
        echo "[AUTO: Ja]"
        return 0
    fi
    if [ "$USE_WHIPTAIL" = true ]; then
        if whiptail --title "$title" --yesno "$question" 14 70; then
            return 0  # Ja
        else
            return 1  # Nein
        fi
    else
        echo "=== $title ==="
        echo "$question"
        read -p "[j/n]: " answer
        if [[ "$answer" =~ ^[JjYy]$ ]]; then
            return 0
        else
            return 1
        fi
    fi
}

# Funktion: Zeigt einen Fortschritts-Gauge
# Parameter: $1 = Titel, $2 = Prozent
function progress_dialog() {
    local title="$1"
    local percent="$2"
    if [ "$USE_WHIPTAIL" = true ]; then
        echo "$percent" | whiptail --title "$title" --gauge "Bitte warten..." 8 60 0
    else
        echo "[$percent%] $title"
    fi
}

# Funktion: Zeigt einen Schritt-für-Schritt Dialog
# Parameter: $1 = Titel, $2 = Beschreibung, $3 = Schritt-Details
function step_dialog() {
    local title="$1"
    local description="$2"
    local details="$3"

    # Im Admin-Modus nur kurze Nachricht
    if [ "${MCI_MODE}" = "admin" ]; then
        echo ">>> SCHRITT: $title"
        return 0
    fi

    if [ "$USE_WHIPTAIL" = true ]; then
        whiptail --title "Schritt: $title" --msgbox "$description\n\n$details" 18 75
    else
        echo ""
        echo ">>> SCHRITT: $title"
        echo "$description"
        # Details nur im Anfängermodus anzeigen
        if is_beginner_mode; then
            echo "$details"
        fi
        echo ""
    fi
}

function notify {
  echo -en "\033[32m$*\033[0m"
  # Im Auto-Modus nicht auf Eingabe warten
  if is_auto_mode; then
    echo ""
  else
    echo -n "> "
    read -r
  fi
}

# ============================================================================
# WILLKOMMEN-DIALOG
# ============================================================================
# Dieser Dialog erklärt dem Nutzer, was der Image Builder macht.
# ============================================================================
info_dialog "MCI Coaching OS - Image Builder" \
"Willkommen zum MCI Coaching OS Image Builder!

Was wird jetzt passieren?
━━━━━━━━━━━━━━━━━━━━━━━━
1. Benötigte Programme werden installiert
2. Der Datenträger ${DISK} wird partitioniert
3. Ein minimales Debian-System wird installiert
4. KDE Plasma 6 Desktop wird hinzugefügt
5. Der Installer und Lernmaterialien werden kopiert
6. Das Image wird bootfähig gemacht

HINWEIS: Dieser Vorgang kann 30-60 Minuten dauern.

Drücke OK, um fortzufahren."

notify install required packages
apt update -y
DEBIAN_FRONTEND=noninteractive apt install -y \
    btrfs-progs \
    debootstrap \
    dosfstools \
    golang-go \
    npm \
    systemd-repart \
    uuid-runtime \
    whiptail

if [ ! -f efi-part.uuid ]; then
    echo generate uuid for efi partition
    uuidgen > efi-part.uuid
fi
if [ ! -f installer-image-part.uuid ]; then
    echo generate uuid for installer image partition
    uuidgen > installer-image-part.uuid
fi
efi_uuid=$(cat efi-part.uuid)
installer_image_uuid=$(cat installer-image-part.uuid)

# ============================================================================
# WARNUNG VOR PARTITIONIERUNG
# ============================================================================
# WICHTIG: Hier wird der Datenträger gelöscht! Der Nutzer muss bestätigen.
# ============================================================================
if ! yesno_dialog "ACHTUNG: Datenträger löschen?" \
"Der Datenträger ${DISK} wird jetzt partitioniert.

╔══════════════════════════════════════════════════════════════════╗
║  WARNUNG: ALLE DATEN AUF ${DISK} WERDEN GELÖSCHT!  ║
╚══════════════════════════════════════════════════════════════════╝

FÜR SCHÜLER: Was ist Partitionieren?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Eine Festplatte ist wie ein großes Regal. Partitionieren bedeutet,
Trennwände einzuziehen, um verschiedene Bereiche zu schaffen:
- EFI-Partition: Hier liegt der Bootloader (startet das System)
- Root-Partition: Hier liegt das Linux-Betriebssystem

Möchtest du fortfahren?"; then
    echo "Abbruch durch Benutzer"
    exit 1
fi

notify setting up partitions on ${DISK}
mkdir -p /mnt/btrfs1
mkdir -p ${target}/home
rm -rf repart.d
mkdir -p repart.d

cat <<EOF > repart.d/01_efi.conf
[Partition]
Type=esp
UUID=${efi_uuid}
SizeMinBytes=300M
SizeMaxBytes=300M
Format=vfat
EOF

# ============================================================================
# Partition 2: Root-Partition für das MCI Coaching OS Image
# ============================================================================
# Diese Partition enthält das komplette Installer-System mit:
# - Debian Testing Basissystem
# - KDE Plasma 6 Desktop
# - Installer-Anwendung
# - Lernmaterialien
# ============================================================================
cat <<EOF > repart.d/02_baseImage.conf
[Partition]
Type=root
Label=MCI Coaching OS Installer
UUID=${installer_image_uuid}
SizeMinBytes=200M
Format=btrfs
MakeDirectories=/@ /@swap /@home
Subvolumes=/@ /@swap /@home
GrowFileSystem=on
Encrypt=off
EOF

if [ ! -f disk_wiped.txt ]; then
  wipefs --all ${DISK}
  touch disk_wiped.txt
fi

# sector-size: see https://github.com/systemd/systemd/issues/37801
# remove with systemd 258
systemd-repart --sector-size=512 --empty=allow --no-pager --definitions=repart.d --dry-run=no ${DISK}

# ============================================================================
# LOOP-DEVICE UNTERSTÜTZUNG
# ============================================================================
# Loop-Devices haben keine /dev/disk/by-partuuid/ Links.
# Wir verwenden kpartx um Partition-Mappings zu erstellen.
# ============================================================================
if [[ "${DISK}" == /dev/loop* ]]; then
    echo "Loop-Device erkannt: ${DISK}"
    echo "Verwende kpartx für Partition-Mappings..."

    # kpartx erstellt /dev/mapper/loopXp1, /dev/mapper/loopXp2
    kpartx -av "${DISK}"
    sleep 1  # Kurze Pause für udev

    # Extrahiere den loop-Namen (z.B. "loop0" aus "/dev/loop0")
    loop_name=$(basename "${DISK}")

    # Setze die Device-Pfade für Loop-Devices
    efi_device="/dev/mapper/${loop_name}p1"
    root_device="/dev/mapper/${loop_name}p2"

    # Für das finale System verwenden wir trotzdem PARTUUID
    # (wird beim Kopieren auf echte Hardware korrekt sein)
    kernel_params="rw quiet root=PARTUUID=${installer_image_uuid} rootfstype=btrfs rootflags=subvol=@ splash"

    echo "EFI-Device: ${efi_device}"
    echo "Root-Device: ${root_device}"
else
    # Normale Block-Devices verwenden /dev/disk/by-partuuid/
    root_device=/dev/disk/by-partuuid/${installer_image_uuid}
    efi_device=/dev/disk/by-partuuid/${efi_uuid}
    kernel_params="rw quiet root=${root_device} rootfstype=btrfs rootflags=subvol=@ splash"
fi

if mountpoint -q "/mnt/btrfs1" ; then
    echo top-level subvolume already mounted on /mnt/btrfs1
else
    notify mount top-level subvolume on /mnt/btrfs1
    mkdir -p /mnt/btrfs1
    mount "${root_device}" /mnt/btrfs1 -o ${FSFLAGS},subvolid=5
fi

if [ -f $BOOTSTRAP_IMAGE ]; then
  notify receiving bootstrap data from $BOOTSTRAP_IMAGE
  btrfs receive -f $BOOTSTRAP_IMAGE /mnt/btrfs1/
  (cd /mnt/btrfs1; btrfs subvolume delete @; btrfs subvolume snapshot mci_coaching_os_bootstrap @; btrfs subvolume delete mci_coaching_os_bootstrap)
fi

if mountpoint -q "${target}" ; then
    echo root subvolume already mounted on ${target}
else
    notify mount root and home subvolume on ${target}
    mkdir -p ${target}
    mount "${root_device}" ${target} -o ${FSFLAGS},subvol=@
    mkdir -p ${target}/home
    mount "${root_device}" ${target}/home -o ${FSFLAGS},subvol=@home
fi

mkdir -p ${target}/var/cache/apt/archives
if mountpoint -q "${target}/var/cache/apt/archives" ; then
    echo apt cache directory already bind mounted on target
else
    notify bind mounting apt cache directory to target
    mount /var/cache/apt/archives ${target}/var/cache/apt/archives -o bind
fi

# ============================================================================
# SCHRITT: DEBOOTSTRAP - DEBIAN BASIS INSTALLIEREN
# ============================================================================
if [ ! -f ${target}/etc/debian_version ]; then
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

    notify install debian on ${target}
    # Verwende deutschen Mirror für schnelleren und zuverlässigeren Download
    debootstrap ${DEBIAN_VERSION} ${target} http://ftp.de.debian.org/debian
fi

if mountpoint -q "${target}/proc" ; then
    echo bind mounts already set up on ${target}
else
    notify bind mount dev, proc, sys, run, var/tmp on ${target}
    mount -t proc none ${target}/proc
    mount --make-rslave --rbind /sys ${target}/sys
    mount --make-rslave --rbind /dev ${target}/dev
    mount --make-rslave --rbind /run ${target}/run
    mount --make-rslave --rbind /var/tmp ${target}/var/tmp
    mount -t tmpfs tmpfs ${target}/boot
fi

# ============================================================================
# APT SOURCES LIST FÜR DEBIAN TESTING (Rolling Release)
# ============================================================================
# Testing enthält immer die aktuellste Software inkl. KDE Plasma 6.
# Neue Pakete kommen nach 2-10 Tagen Testzeit aus Unstable.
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

# Haupt-Repository (HTTP für initiales Setup ohne ca-certificates)
deb http://deb.debian.org/debian/ testing contrib main non-free non-free-firmware
# deb-src http://deb.debian.org/debian/ testing contrib main non-free non-free-firmware

# Updates
deb http://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware
# deb-src http://deb.debian.org/debian/ testing-updates contrib main non-free non-free-firmware

# Sicherheitsupdates
deb http://deb.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
# deb-src http://deb.debian.org/debian-security/ testing-security contrib main non-free non-free-firmware
EOF

# Alte .sources Dateien entfernen falls vorhanden
rm -f ${target}/etc/apt/sources.list.d/debian.sources
rm -f ${target}/etc/apt/sources.list.d/debian-backports.sources

notify enable 32bit
chroot ${target}/ dpkg --add-architecture i386

notify "preconfigure locales (ignore warnings in this step)"
echo "locales locales/locales_to_be_generated multiselect     en_US.UTF-8 UTF-8" | chroot ${target}/ debconf-set-selections

notify install required packages on ${target}
cat <<EOF > ${target}/tmp/packages.txt
btrfsmaintenance
ca-certificates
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
cat <<EOF > ${target}/tmp/packages_backports.txt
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
# ============================================================================
# SCHRITT: PAKETE INSTALLIEREN
# ============================================================================
step_dialog "Pakete installieren" \
"Jetzt werden alle benötigten Pakete installiert." \
"FÜR SCHÜLER: Was sind Pakete?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Pakete sind vorgefertigte Software-Bündel. Statt Programme selbst
zu kompilieren (aus Quellcode zu bauen), laden wir fertige Pakete
aus dem Debian-Repository herunter.

Beispiele:
- btrfs-progs: Werkzeuge für das Btrfs-Dateisystem
- cryptsetup: Verschlüsselungswerkzeuge
- plymouth: Zeigt den Startbildschirm beim Booten"

cat <<EOF > ${target}/tmp/run2.sh
#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt update
# Hinweis: Bei Debian Testing kommen alle Pakete aus dem gleichen Repository.
# Es gibt keine Backports, da Testing bereits die aktuellsten Pakete hat.
xargs apt install -y < /tmp/packages.txt
xargs apt install -y < /tmp/packages_backports.txt
EOF
chroot ${target}/ bash /tmp/run2.sh

# ============================================================================
# KDE PLASMA 6 DESKTOP FÜR DAS IMAGE INSTALLIEREN
# ============================================================================
# Das Installer-Image enthält KDE Plasma 6 als Live-Desktop-Umgebung.
# Von hier aus kann der Nutzer den Browser-basierten Installer starten.
# ============================================================================
notify "Installiere KDE Plasma 6 Desktop für das Installer-Image..."
# Hinweis: plasma-workspace-wayland und kde-l10n-de wurden in Debian Testing entfernt
# Wayland-Support ist jetzt in plasma-workspace integriert
# Deutsche Übersetzungen kommen mit task-german-kde-desktop
chroot ${target}/ apt install -y task-kde-desktop task-german-kde-desktop

if mountpoint -q "${target}/var/cache/apt/archives" ; then
    notify unmounting apt cache directory from target
    umount ${target}/var/cache/apt/archives
else
    echo  apt cache directory not mounted to target
fi

# ============================================================================
# PAKETE FÜR OFFLINE-INSTALLATION HERUNTERLADEN
# ============================================================================
# Diese Pakete werden heruntergeladen, damit die Installation auch ohne
# Internetverbindung funktioniert. Das ist besonders wichtig für Schulen
# mit eingeschränktem Netzwerkzugang.
# ============================================================================
notify "Lade zusätzliche Pakete für Offline-Installation herunter..."
cat <<EOF > ${target}/tmp/run3.sh
#!/bin/bash
set -e

export DEBIAN_FRONTEND=noninteractive

# Basis-Pakete für die Installation
apt install -y --download-only locales openssh-server flatpak

# System-Pakete (aus Testing, keine Backports nötig)
apt install -y --download-only systemd-boot dracut linux-image-amd64 popularity-contest

# NVIDIA-Treiber für Grafikkarten (optional bei Installation)
apt install -y --download-only linux-headers-amd64 nvidia-driver nvidia-driver-libs:i386 || true

# KDE-spezifische Flatpak-Integration
apt install -y --download-only plasma-discover-backend-flatpak
EOF
chroot ${target}/ bash /tmp/run3.sh

notify cleaning up
chroot ${target}/ apt autoremove -y
rm -f ${target}/etc/machine-id
rm -f ${target}/etc/crypttab
rm -f ${target}/var/log/*log
rm -f ${target}/var/log/apt/*log

if [ ! -f first_phase_done.txt ]; then
  notify create snapshot after first phase
  (cd /mnt/btrfs1; btrfs subvolume snapshot -r @ mci_coaching_os_bootstrap)
  mkdir -p "$(dirname "$BOOTSTRAP_IMAGE")"
  if [ ! -f $BOOTSTRAP_IMAGE ]; then
    notify storing bootstrap data to $BOOTSTRAP_IMAGE
    btrfs send --compressed-data /mnt/btrfs1/mci_coaching_os_bootstrap > $BOOTSTRAP_IMAGE
  fi
  touch first_phase_done.txt
fi

function install_file() {
  echo "Copying $1 to ${target}"
  rm -rf "${target:?}/$1"
  cp -r "${SCRIPT_DIR}/installer-files/$1" "${target}/$1"
}

if mountpoint -q "${target}/var/cache/apt/archives" ; then
    echo apt cache directory already bind mounted on target
else
    notify bind mounting apt cache directory to target
    mount /var/cache/apt/archives ${target}/var/cache/apt/archives -o bind
fi

if mountpoint -q "${target}/boot/efi" ; then
    echo efi esp partition ${efi_device} already mounted on ${target}/boot/efi
else
    notify mount efi esp partition ${efi_device} on ${target}/boot/efi
    mkdir -p ${target}/boot/efi
    mount "${efi_device}" ${target}/boot/efi -o umask=077
fi

notify setup fstab
mkdir -p ${target}/root/btrfs1
cat <<EOF > ${target}/etc/fstab
PARTUUID=${installer_image_uuid} / btrfs defaults,subvol=@,x-systemd.growfs 0 1
PARTUUID=${installer_image_uuid} /home btrfs defaults,subvol=@home 0 1
PARTUUID=${installer_image_uuid} /root/btrfs1 btrfs defaults,subvolid=5 0 1
PARTUUID=${efi_uuid} /boot/efi vfat defaults,umask=077 0 2
EOF

# TODO use systemd-firstboot

if grep -qs 'root:\$' ${target}/etc/shadow ; then
    echo root password already set up
else
    notify set up root password
    echo "root:live" > ${target}/tmp/passwd
    chroot ${target}/ bash -c "chpasswd < /tmp/passwd"
    rm ${target}/tmp/passwd
fi

if grep -qs "^${USERNAME}:" ${target}/etc/shadow ; then
    echo ${USERNAME} user already set up
else
    notify set up ${USERNAME} user
    chroot ${target}/ useradd -m ${USERNAME} -s /bin/bash -G sudo
    echo "${USERNAME}:live" > ${target}/tmp/passwd
    chroot ${target}/ bash -c "chpasswd < /tmp/passwd"
    rm ${target}/tmp/passwd
fi

notify setup systemd-repart
mkdir -p ${target}/etc/repart.d
install_file etc/repart.d/01-installer.conf

# place the icon in the apps menu
mkdir -p ${target}/usr/share/applications
install_file usr/share/applications/installer.desktop
# kde - place the icon on the desktop
mkdir -p ${target}/home/live/Desktop
install_file home/live/Desktop/installer.desktop
# ============================================================================
# KDE PLASMA WELCOME CENTER ANPASSEN
# ============================================================================
# Das KDE Welcome Center zeigt beim ersten Start hilfreiche Informationen.
# Hier wird es für MCI Coaching OS angepasst.
# ============================================================================
mkdir -p ${target}/home/live/.config
install_file home/live/.config/plasma-welcomerc
mkdir -p ${target}/usr/share/pixmaps
# MCI Logo (wird vom Nutzer bereitgestellt, Platzhalter für jetzt)
install_file usr/share/pixmaps/Ceratopsian_installer.svg
mkdir -p ${target}/usr/share/plasma/plasma-welcome
install_file usr/share/plasma/plasma-welcome/intro-customization.desktop

# ============================================================================
# LERNEINHEITEN FÜR DAS INSTALLER-IMAGE
# ============================================================================
# Die Lerneinheiten werden auch auf das Installer-Image kopiert, damit sie
# nach der Installation auf dem Zielsystem verfügbar sind.
# ============================================================================
if [ -d "${SCRIPT_DIR}/installer-files/usr/share/mci-coaching-os" ]; then
    notify "Kopiere MCI Coaching OS Lerneinheiten..."
    mkdir -p ${target}/usr/share/mci-coaching-os
    cp -r ${SCRIPT_DIR}/installer-files/usr/share/mci-coaching-os/* ${target}/usr/share/mci-coaching-os/
fi

# Hinweis: GNOME-Konfiguration (dconf) wurde entfernt, da MCI Coaching OS
# ausschließlich KDE Plasma verwendet.

chown -R 1000:1000 ${target}/home/live

notify configuring dracut
mkdir -p ${target}/etc/dracut.conf.d
cat <<EOF > ${target}/etc/dracut.conf.d/90-mci.conf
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

# ============================================================================
# SCHRITT: INSTALLER-PAKETE INSTALLIEREN
# ============================================================================
step_dialog "Installer-Pakete" \
"Jetzt werden die Pakete installiert, die der Installer benötigt." \
"FÜR SCHÜLER: Was sind diese Pakete?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
- systemd-boot: Moderner Bootloader für UEFI-Systeme
- dracut: Erstellt die initramfs (Mini-Linux beim Start)
- cryptsetup: Ermöglicht Festplattenverschlüsselung (LUKS)
- debootstrap: Installiert Debian von Grund auf neu"

notify install required installer packages on ${target}
mkdir -p ${target}/etc/systemd/system
cat <<EOF > ${target}/tmp/run1.sh
#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt update -y
apt upgrade -y
apt install -y debootstrap uuid-runtime pv
# Bei Debian Testing sind alle Pakete aktuell - keine Backports nötig
apt install -y curl systemd-boot systemd-boot-efi-amd64-signed shim-signed systemd-repart dracut cryptsetup nvidia-detect
apt purge initramfs-tools initramfs-tools-core initramfs-tools-bin busybox klibc-utils libklibc -y
systemctl enable NetworkManager.service
systemctl disable systemd-networkd.service  # kämpft mit NetworkManager
systemctl disable systemd-networkd.socket
systemctl disable systemd-networkd-wait-online.service
systemctl mask systemd-networkd-wait-online.service
systemctl disable apt-daily-upgrade.timer
systemctl disable apt-daily.timer
EOF
chroot ${target}/ bash /tmp/run1.sh

# ============================================================================
# SCHRITT: LINUX-KERNEL INSTALLIEREN
# ============================================================================
step_dialog "Linux-Kernel" \
"Der Linux-Kernel wird installiert - das Herzstück des Betriebssystems." \
"FÜR SCHÜLER: Was ist der Kernel?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Der Kernel ist das 'Gehirn' von Linux. Er:
- Verwaltet die Hardware (CPU, RAM, Festplatten)
- Teilt die Rechenzeit zwischen Programmen auf
- Steuert Geräte wie Tastatur, Maus, Netzwerk

Ohne Kernel würde kein Programm funktionieren!"

notify install kernel on ${target}
cat <<EOF > ${target}/tmp/run1.sh
#!/bin/bash
set -euo pipefail

# Siehe: https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1095646
# Workaround für dracut-Integration
ln -s /dev/null /etc/kernel/install.d/50-dracut.install

export DEBIAN_FRONTEND=noninteractive
# Bei Debian Testing ist der aktuelle Kernel direkt verfügbar
apt install -y linux-image-amd64
EOF
chroot ${target}/ bash /tmp/run1.sh

echo configuring autologin
mkdir -p ${target}/etc/sddm.conf.d/
install_file etc/sddm.conf.d/autologin.conf
mkdir -p ${target}/etc/gdm3
install_file etc/gdm3/daemon.conf
mkdir -p ${target}/etc/lightdm/lightdm.conf.d
install_file etc/lightdm/lightdm.conf.d/10-autologin.conf

notify cleaning up
chroot ${target}/ apt autoremove -y
rm -f ${target}/etc/machine-id
rm -f ${target}/etc/crypttab
rm -f ${target}/var/log/*log
rm -f ${target}/var/log/apt/*log

# ============================================================================
# SCHRITT: FRONTEND UND BACKEND BAUEN
# ============================================================================
step_dialog "Installer kompilieren" \
"Jetzt werden Frontend und Backend des Installers gebaut." \
"FÜR SCHÜLER: Was passiert hier?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Der MCI Coaching OS Installer besteht aus zwei Teilen:

1. FRONTEND (Vue.js + JavaScript):
   Das ist die Weboberfläche, die du im Browser siehst.
   npm baut daraus optimierte HTML/CSS/JS-Dateien.

2. BACKEND (Go):
   Das ist der Server, der im Hintergrund läuft.
   Go kompiliert den Quellcode zu einer ausführbaren Datei."

notify building the frontend
(cd "${SCRIPT_DIR}/frontend" && npm install && npm run build)
mkdir -p "${SCRIPT_DIR}/installer-files/var/www/html/opinionated-debian-installer"
cp -r ${SCRIPT_DIR}/frontend/dist/* "${SCRIPT_DIR}/installer-files/var/www/html/opinionated-debian-installer"

notify copying the opinionated debian installer to ${target}
cp "${SCRIPT_DIR}/installer.sh" "${target}/"
chmod +x ${target}/installer.sh
mkdir -p ${target}/var/www/html
install_file var/www/html/opinionated-debian-installer
install_file etc/systemd/system/installer_backend.service
install_file boot/efi/installer.ini
chroot ${target}/ systemctl enable installer_backend

notify building the backend
if [ -f "${SCRIPT_DIR}/backend/opinionated-installer" ]; then
    notify "Backend-Binary existiert bereits, ueberspringe Build"
else
    (cd "${SCRIPT_DIR}/backend" && CGO_ENABLED=0 go build -v -ldflags="-s -w" -o opinionated-installer ./cmd/installer/)
fi

notify installing tui frontend
cp "${SCRIPT_DIR}/backend/opinionated-installer" "${target}/sbin/opinionated-installer"
chmod +x ${target}/sbin/opinionated-installer
install_file etc/systemd/system/installer_tui.service
cat <<EOF > ${target}/tmp/run1.sh
#!/bin/bash
set -euo pipefail

if systemctl is-enabled display-manager.service ; then
    echo "A login manager enabled in systemd, disabling installer TUI frontend"
    systemctl disable installer_tui.service
    # we need to remove the file because systemd.preset would re-enable the unit
    rm /etc/systemd/system/installer_tui.service
else
    echo "No login manager enabled in systemd, enabling installer TUI frontend"
    systemctl enable installer_tui.service
fi
EOF
chroot ${target}/ bash /tmp/run1.sh
rm -f ${target}/tmp/run1.sh

notify note the filesystem usage
df -h ${target}
btrfs filesystem df ${target}
df -h ${target}/boot/efi

notify umounting the installer filesystem
sync
umount -R ${target}
umount -R /mnt/btrfs1

# ============================================================================
# ERFOLGS-DIALOG
# ============================================================================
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
