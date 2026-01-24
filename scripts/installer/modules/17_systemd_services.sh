#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Systemd-Services Installation
# ============================================================================
# Dieses Modul installiert die Systemd-Services fuer:
# - mci-firstboot: Ersteinrichtung nach Installation
# - mci-security-audit: Taegliche Sicherheitspruefung
# - mci-health-monitor: Kontinuierliche Systemueberwachung
# - User-Services: Backup und Wallpaper-Wechsel
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FUER SCHUELER: Was sind Systemd-Services?
# ============================================================================
# Systemd ist das Programm, das deinen Computer beim Starten organisiert.
# Ein Service ist wie ein Helfer, der automatisch im Hintergrund arbeitet:
#
# - mci-firstboot: Richtet alles ein beim ersten Start
# - mci-security-audit: Prueft jeden Tag ob alles sicher ist
# - mci-health-monitor: Achtet darauf dass nichts schief laeuft
# - mci-backup.timer: Sichert deine Dateien automatisch
# - mci-wallpaper.timer: Wechselt Tag/Nacht-Hintergrund
# ============================================================================

# Dieses Modul benoetigt folgende Variablen:
# - target: Mount-Punkt fuer das neue System

# ============================================================================
# SYSTEM-SERVICES INSTALLIEREN
# ============================================================================

install_system_services() {
    notify "Installiere System-Services..."

    local services=(
        "mci-zram.service"
        "mci-security-audit.service"
        "mci-security-audit.timer"
        "mci-health-monitor.service"
        "mci-firstboot.service"
    )

    # Services kopieren
    for service in "${services[@]}"; do
        local src="/usr/share/mci-coaching-os/systemd/system/${service}"
        local dest="${target}/etc/systemd/system/${service}"

        if [ -f "$src" ]; then
            cp "$src" "$dest"
            log "System-Service installiert: $service"
        elif [ -f "${target}/etc/systemd/system/${service}" ]; then
            log "System-Service bereits vorhanden: $service"
        else
            warn "System-Service nicht gefunden: $service"
        fi
    done

    # Services aktivieren
    chroot "${target}" systemctl enable mci-zram.service 2>/dev/null || true
    chroot "${target}" systemctl enable mci-security-audit.timer 2>/dev/null || true
    chroot "${target}" systemctl enable mci-health-monitor.service 2>/dev/null || true
    chroot "${target}" systemctl enable mci-firstboot.service 2>/dev/null || true

    success "System-Services installiert"
}

# ============================================================================
# USER-SERVICES INSTALLIEREN
# ============================================================================

install_user_services() {
    notify "Installiere User-Services..."

    local user_services=(
        "mci-backup.service"
        "mci-backup.timer"
        "mci-wallpaper-day.service"
        "mci-wallpaper-day.timer"
        "mci-wallpaper-night.service"
        "mci-wallpaper-night.timer"
    )

    # Systemweites User-Service-Verzeichnis
    mkdir -p "${target}/etc/systemd/user"

    # Services kopieren
    for service in "${user_services[@]}"; do
        local src="/usr/share/mci-coaching-os/systemd/user/${service}"
        local dest="${target}/etc/systemd/user/${service}"

        if [ -f "$src" ]; then
            cp "$src" "$dest"
            log "User-Service installiert: $service"
        elif [ -f "${target}/etc/systemd/user/${service}" ]; then
            log "User-Service bereits vorhanden: $service"
        else
            warn "User-Service nicht gefunden: $service"
        fi
    done

    # User-Services in Skeleton kopieren fuer neue Benutzer
    mkdir -p "${target}/etc/skel/.config/systemd/user"

    for service in "${user_services[@]}"; do
        if [ -f "${target}/etc/systemd/user/${service}" ]; then
            # Symlink im Skeleton erstellen
            ln -sf "/etc/systemd/user/${service}" \
                "${target}/etc/skel/.config/systemd/user/${service}" 2>/dev/null || true
        fi
    done

    success "User-Services installiert"
}

# ============================================================================
# APPARMOR-PROFILE INSTALLIEREN
# ============================================================================

install_apparmor_profiles() {
    notify "Installiere AppArmor-Profile..."

    local profiles=(
        "mci-firefox"
        "mci-chromium"
        "mci-libreoffice"
        "mci-vlc"
        "mci-thunderbird"
        "mci-ollama"
        "mci-open-webui"
    )

    # Profil-Verzeichnis erstellen
    mkdir -p "${target}/etc/apparmor.d"

    # Profile kopieren
    for profile in "${profiles[@]}"; do
        local src="/usr/share/mci-coaching-os/apparmor/${profile}"
        local dest="${target}/etc/apparmor.d/${profile}"

        if [ -f "$src" ]; then
            cp "$src" "$dest"
            log "AppArmor-Profil installiert: $profile"
        elif [ -f "${target}/etc/apparmor.d/${profile}" ]; then
            log "AppArmor-Profil bereits vorhanden: $profile"
        else
            warn "AppArmor-Profil nicht gefunden: $profile"
        fi
    done

    success "AppArmor-Profile installiert"
}

# ============================================================================
# MODPROBE-BLACKLISTS INSTALLIEREN
# ============================================================================

install_modprobe_blacklists() {
    notify "Installiere Modprobe-Blacklists..."

    local blacklists=(
        "mci-fs-blacklist.conf"
        "mci-network-blacklist.conf"
        "mci-misc-blacklist.conf"
    )

    # Modprobe-Verzeichnis erstellen
    mkdir -p "${target}/etc/modprobe.d"

    # Blacklists kopieren
    for blacklist in "${blacklists[@]}"; do
        local src="/usr/share/mci-coaching-os/modprobe/${blacklist}"
        local dest="${target}/etc/modprobe.d/${blacklist}"

        if [ -f "$src" ]; then
            cp "$src" "$dest"
            log "Modprobe-Blacklist installiert: $blacklist"
        elif [ -f "${target}/etc/modprobe.d/${blacklist}" ]; then
            log "Modprobe-Blacklist bereits vorhanden: $blacklist"
        else
            warn "Modprobe-Blacklist nicht gefunden: $blacklist"
        fi
    done

    success "Modprobe-Blacklists installiert"
}

# ============================================================================
# SICHERHEITS-TOOLS INSTALLIEREN
# ============================================================================

install_security_tools() {
    notify "Installiere Sicherheits-Tools..."

    local tools=(
        "mci-security-audit"
        "mci-health-monitor"
        "mci-firstboot"
        "mci-backup"
        "mci-wallpaper-switch"
    )

    # Tools installieren
    for tool in "${tools[@]}"; do
        local src="/usr/share/mci-coaching-os/tools/${tool}"
        local dest="${target}/usr/local/bin/${tool}"

        if [ -f "$src" ]; then
            cp "$src" "$dest"
            chmod +x "$dest"
            log "Security-Tool installiert: $tool"
        elif [ -f "${target}/usr/local/bin/${tool}" ]; then
            chmod +x "${target}/usr/local/bin/${tool}"
            log "Security-Tool bereits vorhanden: $tool"
        else
            warn "Security-Tool nicht gefunden: $tool"
        fi
    done

    success "Sicherheits-Tools installiert"
}

# ============================================================================
# VERZEICHNISSE ERSTELLEN
# ============================================================================

create_security_directories() {
    notify "Erstelle Sicherheits-Verzeichnisse..."

    # MCI-Log-Verzeichnis
    mkdir -p "${target}/var/log/mci-coaching"
    chmod 750 "${target}/var/log/mci-coaching"

    # MCI-Daten-Verzeichnis
    mkdir -p "${target}/var/lib/mci-coaching"
    chmod 755 "${target}/var/lib/mci-coaching"

    success "Sicherheits-Verzeichnisse erstellt"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_systemd_info() {
    echo ""
    echo "=========================================================================="
    echo "                 SYSTEMD-SERVICES INSTALLIERT"
    echo "=========================================================================="
    echo ""
    echo "System-Services:"
    echo "  mci-zram.service         ZRAM-Swap beim Start"
    echo "  mci-firstboot.service    Ersteinrichtung (einmalig)"
    echo "  mci-health-monitor       Kontinuierliche Ueberwachung"
    echo "  mci-security-audit.timer Taegliche Sicherheitspruefung (03:00)"
    echo ""
    echo "User-Services (fuer jeden Benutzer):"
    echo "  mci-backup.timer         Automatisches Backup (12:00)"
    echo "  mci-wallpaper-day.timer  Tag-Hintergrund (07:00)"
    echo "  mci-wallpaper-night.timer Nacht-Hintergrund (20:00)"
    echo ""
    echo "Aktivierung der User-Services:"
    echo "  systemctl --user enable mci-backup.timer"
    echo "  systemctl --user enable mci-wallpaper-day.timer"
    echo "  systemctl --user enable mci-wallpaper-night.timer"
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_systemd_services() {
    echo ""
    echo "=========================================================================="
    echo "       SCHRITT 17: SYSTEMD-SERVICES UND SICHERHEIT INSTALLIEREN"
    echo "=========================================================================="
    echo ""

    create_security_directories
    install_security_tools
    install_system_services
    install_user_services
    install_apparmor_profiles
    install_modprobe_blacklists
    show_systemd_info

    log "Systemd-Services-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgefuehrt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_systemd_services
fi
