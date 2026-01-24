#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Basissystem (Debootstrap)
# ============================================================================
# Dieses Modul installiert das Debian-Basissystem mittels Debootstrap.
# Debootstrap lädt die grundlegenden Pakete herunter und richtet ein
# minimales Debian-System ein.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Debootstrap?
# ============================================================================
# "Debootstrap" bedeutet "Debian Bootstrap" - Bootstrap ist Englisch für
# "Stiefelriemen" und kommt von der Redewendung "sich an den eigenen
# Stiefelriemen hochziehen" (unmöglich, aber beschreibt Selbstaufbau).
#
# In der Informatik bedeutet "Bootstrap" das Starten eines Systems aus
# dem Nichts heraus. Debootstrap:
#
#   1. Lädt minimale Pakete von Debian-Servern
#   2. Entpackt sie in ein Verzeichnis
#   3. Konfiguriert die Grundstruktur
#   4. Macht das Verzeichnis zu einem funktionierenden Linux!
#
# ┌─────────────────────────────────────────────────────────────┐
# │                    DEBOOTSTRAP-PROZESS                      │
# ├─────────────────────────────────────────────────────────────┤
# │  1. Paketlisten       →  Welche Pakete werden benötigt?    │
# │  2. Download          →  .deb Dateien herunterladen        │
# │  3. Entpacken         →  Dateien ins Ziel extrahieren      │
# │  4. Konfiguration     →  dpkg und apt einrichten           │
# │  5. Fertig!           →  Minimales Debian-System           │
# └─────────────────────────────────────────────────────────────┘
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - DEBIAN_VERSION: "testing" oder spezifische Version
# - efi_partition: Pfad zur EFI-Partition

# ============================================================================
# DEBOOTSTRAP AUSFÜHREN
# ============================================================================
# Installiert ein minimales Debian-System im Zielverzeichnis.
# ============================================================================

run_debootstrap() {
    # Prüfen ob bereits installiert
    if [ -f "${target}/etc/debian_version" ]; then
        echo "Debian bereits installiert auf ${target}"
        return 0
    fi

    notify "Installiere Debian-Basissystem auf ${target}..."

    # Debootstrap ausführen
    # Syntax: debootstrap <version> <ziel> <mirror>
    debootstrap ${DEBIAN_VERSION} ${target} http://deb.debian.org/debian

    if [ $? -eq 0 ]; then
        success "Debian-Basissystem erfolgreich installiert"
        log "Debootstrap erfolgreich: $(cat ${target}/etc/debian_version)"
    else
        error "Debootstrap fehlgeschlagen!"
        return 1
    fi
}

# ============================================================================
# BIND-MOUNTS EINRICHTEN
# ============================================================================
# Für die Chroot-Umgebung brauchen wir Zugriff auf spezielle Verzeichnisse
# des Host-Systems. "Bind-Mount" bedeutet, dass ein Verzeichnis an zwei
# Stellen gleichzeitig verfügbar ist.
#
# ┌─────────────────────────────────────────────────────────────┐
# │  Host-System              Bind-Mount       Chroot (/target) │
# ├─────────────────────────────────────────────────────────────┤
# │  /dev       ─────────────────────────────→ /target/dev     │
# │  /proc      ─────────────────────────────→ /target/proc    │
# │  /sys       ─────────────────────────────→ /target/sys     │
# │  /run       ─────────────────────────────→ /target/run     │
# └─────────────────────────────────────────────────────────────┘
# ============================================================================

setup_bind_mounts() {
    # Prüfen ob bereits eingerichtet
    if mountpoint -q "${target}/proc"; then
        echo "Bind-Mounts bereits eingerichtet auf ${target}"
        return 0
    fi

    notify "Richte Bind-Mounts für Chroot ein..."

    # /proc: Virtuelle Dateien über laufende Prozesse
    mount -t proc none ${target}/proc

    # /sys: Virtuelle Dateien über Hardware und Kernel
    mount --make-rslave --rbind /sys ${target}/sys

    # /dev: Gerätedateien (Festplatten, USB, etc.)
    mount --make-rslave --rbind /dev ${target}/dev

    # /run: Laufzeit-Daten (Sockets, PIDs, etc.)
    mount --make-rslave --rbind /run ${target}/run

    # DNS-Konfiguration vom Host kopieren (für Internet-Zugriff)
    mount --bind /etc/resolv.conf ${target}/etc/resolv.conf

    success "Bind-Mounts eingerichtet"
}

# ============================================================================
# EFI-PARTITION MOUNTEN
# ============================================================================
# Die EFI-Partition muss unter /boot/efi eingehängt werden, damit der
# Bootloader später dort installiert werden kann.
# ============================================================================

mount_efi_partition() {
    # Prüfen ob bereits gemountet
    if mountpoint -q "${target}/boot/efi"; then
        echo "EFI-Partition bereits gemountet auf ${target}/boot/efi"
        return 0
    fi

    notify "Mounte EFI-Partition auf ${target}/boot/efi..."

    mkdir -p ${target}/boot/efi
    mount ${efi_partition} ${target}/boot/efi -o umask=077

    success "EFI-Partition gemountet"
}

# ============================================================================
# SYSTEMKONFIGURATION MIT SYSTEMD-FIRSTBOOT
# ============================================================================
# systemd-firstboot konfiguriert grundlegende Systemeinstellungen:
# - Sprache (Locale)
# - Tastaturlayout
# - Zeitzone
# - Hostname (Computername)
# - Root-Passwort
# - Kernel-Parameter
# ============================================================================

configure_system() {
    notify "Konfiguriere Systemeinstellungen (Sprache: Deutsch, Zeitzone: ${TIMEZONE})..."

    systemd-firstboot --root=${target} \
        --locale=${LOCALE} \
        --keymap=${KEYMAP:-de} \
        --timezone=${TIMEZONE} \
        --hostname=${HOSTNAME} \
        --root-password=${ROOT_PASSWORD} \
        --kernel-command-line="${kernel_params}" \
        --force

    # Hostname in /etc/hosts eintragen für lokale Namensauflösung
    echo "127.0.1.1 ${HOSTNAME}" >> ${target}/etc/hosts

    # Deutsche und englische Locale generieren
    echo "locales locales/locales_to_be_generated multiselect de_DE.UTF-8 UTF-8, en_US.UTF-8 UTF-8" | \
        chroot ${target}/ debconf-set-selections
    echo "locales locales/default_environment_locale select de_DE.UTF-8" | \
        chroot ${target}/ debconf-set-selections

    success "Systemkonfiguration abgeschlossen"
}

# ============================================================================
# FSTAB ERSTELLEN
# ============================================================================
# Die /etc/fstab Datei definiert, welche Dateisysteme beim Booten
# eingehängt werden sollen.
# ============================================================================

create_fstab() {
    notify "Erstelle /etc/fstab..."

    # Btrfs-UUID holen
    local btrfs_uuid
    btrfs_uuid=$(lsblk -no UUID "${root_device}")

    # Verzeichnis für Top-Level-Mount erstellen
    mkdir -p ${target}/root/btrfs1

    # fstab schreiben
    cat <<EOF > ${target}/etc/fstab
# ============================================================================
# MCI Coaching OS - Dateisystem-Tabelle (fstab)
# ============================================================================
# Diese Datei definiert, welche Dateisysteme beim Start eingehängt werden.
# Format: <Gerät> <Mountpunkt> <Typ> <Optionen> <Dump> <Pass>
# ============================================================================

# Root-Partition (Btrfs @-Subvolume)
UUID=${btrfs_uuid} / btrfs defaults,subvol=@,${FSFLAGS} 0 1

# Home-Partition (Btrfs @home-Subvolume)
UUID=${btrfs_uuid} /home btrfs defaults,subvol=@home,${FSFLAGS} 0 1

# Btrfs Top-Level für Snapshots und Verwaltung
UUID=${btrfs_uuid} /root/btrfs1 btrfs defaults,subvolid=5,${FSFLAGS} 0 1

# EFI System Partition (Boot)
PARTUUID=${efi_part_uuid} /boot/efi vfat defaults,umask=077 0 2
EOF

    # Swap hinzufügen falls konfiguriert
    if [ ${SWAP_SIZE:-0} -gt 0 ]; then
        cat <<EOF >> ${target}/etc/fstab

# Swap-Subvolume
UUID=${btrfs_uuid} /swap btrfs defaults,subvol=@swap,noatime,${FSFLAGS} 0 0
/swap/swapfile none swap defaults 0 0
EOF
    fi

    success "fstab erstellt"
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

run_bootstrap() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 4: BASISSYSTEM INSTALLIEREN                 ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    # Erklärung für Anfänger anzeigen
    if declare -f show_student_box &>/dev/null; then
        show_student_box "Was ist Debootstrap?" \
"Debootstrap installiert ein minimales Debian 'von Null':

  ┌─────────────────────────────────────────────────────────────┐
  │                    DEBOOTSTRAP-PROZESS                       │
  ├─────────────────────────────────────────────────────────────┤
  │  1. Paketlisten   → Welche Pakete werden benötigt?          │
  │  2. Download      → .deb Dateien herunterladen              │
  │  3. Entpacken     → Dateien ins Ziel extrahieren            │
  │  4. Konfiguration → dpkg und apt einrichten                 │
  │  5. Fertig!       → Minimales Debian-System                 │
  └─────────────────────────────────────────────────────────────┘

Das ist wie das Fundament eines Hauses - darauf bauen wir dann
den Desktop, Programme und die Lernmaterialien auf.

Dieser Schritt dauert einige Minuten und benötigt Internet."
    fi

    # Befehlserklärung anzeigen
    if declare -f show_command_hint &>/dev/null; then
        show_command_hint \
            "debootstrap ${DEBIAN_VERSION} ${target} http://deb.debian.org/debian" \
            "Installiert Debian ${DEBIAN_VERSION} im Verzeichnis ${target}"
    fi

    run_debootstrap
    setup_bind_mounts
    mount_efi_partition
    configure_system
    create_fstab

    log "Bootstrap-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    run_bootstrap
fi
