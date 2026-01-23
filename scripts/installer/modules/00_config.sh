#!/bin/bash
# shellcheck disable=SC2034  # Variablen werden in anderen Modulen verwendet

# ============================================================================
# MCI COACHING OS - Modul: Konfiguration
# ============================================================================
# Dieses Modul enthält alle Konfigurationsvariablen für die Installation.
# Es wird als erstes vom Hauptskript geladen.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was sind Konfigurationsvariablen?
# ============================================================================
# Variablen speichern Werte, die das Skript verwendet.
# Beispiel: USERNAME="schueler" speichert den Benutzernamen.
#
# Mit Variablen kann das Skript angepasst werden, ohne den
# eigentlichen Code zu ändern.
# ============================================================================

# ============================================================================
# STANDARD-WERTE
# ============================================================================
# Diese Werte werden verwendet, wenn keine anderen angegeben sind.
# Im interaktiven Modus werden sie als Voreinstellungen angezeigt.
# ============================================================================

# --- Zielgerät ---
# WICHTIG: Alle Daten auf diesem Gerät werden gelöscht!
: "${DISK:=/dev/vda}"

# --- Benutzer-Einstellungen ---
: "${USERNAME:=schueler}"                    # Benutzername (nur Kleinbuchstaben)
: "${USER_FULL_NAME:=MCI Schüler}"           # Vollständiger Name
: "${USER_PASSWORD:=}"                        # Benutzer-Passwort
: "${ROOT_PASSWORD:=}"                        # Administrator-Passwort

# --- Verschlüsselung (DSGVO-konform) ---
: "${DISABLE_LUKS:=false}"                   # false = Festplatte verschlüsseln
: "${LUKS_PASSWORD:=}"                        # Verschlüsselungs-Passwort
: "${ENABLE_MOK_SIGNED_UKI:=true}"           # Sichere Boot-Konfiguration
: "${MOK_ENROLL_PASSWORD:=}"                  # MOK-Registrierungspasswort
: "${ENABLE_TPM:=true}"                       # TPM für automatisches Entsperren

# --- System-Einstellungen ---
: "${HOSTNAME:=mci-workstation}"             # Computername
: "${SWAP_SIZE:=2}"                           # Auslagerungsspeicher in GB
: "${NVIDIA_PACKAGE:=}"                       # NVIDIA-Treiber (leer = auto)
: "${ENABLE_POPCON:=false}"                   # Debian-Umfrage (DSGVO: aus)
: "${ENABLE_FLATHUB:=true}"                   # Flatpak-Apps

# --- Deutsche Lokalisierung ---
: "${LOCALE:=de_DE.UTF-8}"                   # Sprache
: "${TIMEZONE:=Europe/Berlin}"               # Zeitzone
: "${KEYMAP:=de}"                             # Tastaturlayout

# --- Optionale Einstellungen ---
: "${SSH_PUBLIC_KEY:=}"                       # SSH-Schlüssel
: "${AFTER_INSTALLED_CMD:=}"                  # Befehl nach Installation

# --- Bildungseinstellungen ---
: "${SCHOOL_NAME:=}"                          # Schulname (optional)
: "${ENABLE_LEARNING_UNITS:=true}"           # Lerneinheiten installieren

# ============================================================================
# SYSTEM-KONSTANTEN
# ============================================================================
# Diese Werte sollten normalerweise nicht geändert werden.
# ============================================================================

# Debian-Version: "testing" (Rolling Release) für aktuelles KDE Plasma 6
# HINWEIS: Testing = aktuell "Forky" (Debian 14), enthält neuestes Plasma 6
# Für maximale Stabilität kann "trixie" (Debian 13 Stable) verwendet werden
DEBIAN_VERSION=testing

# Dateisystem-Optionen
SHARE_APT_ARCHIVE=false
FSFLAGS="compress=zstd:1"

# Nicht-interaktiver Modus für apt
DEBIAN_FRONTEND=noninteractive
export DEBIAN_FRONTEND

# ============================================================================
# PFADE
# ============================================================================
# target: Hier wird das neue System temporär eingehängt
# top_level_mount: Btrfs Top-Level-Subvolume
# ============================================================================

target=/target
top_level_mount=/mnt/btrfs1

# ============================================================================
# VALIDIERUNG
# ============================================================================
# Prüft ob alle notwendigen Variablen gesetzt sind.
# ============================================================================

validate_config() {
    local errors=0

    if [ "$(id -u)" -ne 0 ]; then
        echo "FEHLER: Dieses Skript muss als root ausgeführt werden" >&2
        errors=$((errors + 1))
    fi

    if [ -z "${DISK}" ]; then
        echo "FEHLER: DISK Variable fehlt" >&2
        errors=$((errors + 1))
    fi

    if [ "${DISABLE_LUKS}" != "true" ] && [ -z "${LUKS_PASSWORD}" ]; then
        echo "FEHLER: LUKS_PASSWORD Variable fehlt" >&2
        errors=$((errors + 1))
    fi

    return $errors
}

# ============================================================================
# HILFSFUNKTIONEN
# ============================================================================

# Gibt eine farbige Nachricht aus und wartet auf Bestätigung
notify() {
    if [ -z "${NON_INTERACTIVE}" ]; then
        echo -en "\033[32m$*\033[0m> "
        read -r
    else
        echo "$*"
    fi
}

# Gibt eine Fehlermeldung aus
error() {
    echo -e "\033[31mFEHLER: $*\033[0m" >&2
}

# Gibt eine Warnmeldung aus
warn() {
    echo -e "\033[33mWARNUNG: $*\033[0m" >&2
}

# Gibt eine Erfolgsmeldung aus
success() {
    echo -e "\033[32m$*\033[0m"
}

# ============================================================================
# BANNER
# ============================================================================

show_banner() {
    echo ""
    echo -e "\033[34m╔═══════════════════════════════════════════════════════════════╗\033[0m"
    echo -e "\033[34m║\033[0m      \033[1;32m MCI COACHING OS \033[0m- Deutsche Bildungs-Distribution       \033[34m║\033[0m"
    echo -e "\033[34m║\033[0m             Basierend auf Debian Testing + KDE Plasma 6         \033[34m║\033[0m"
    echo -e "\033[34m╚═══════════════════════════════════════════════════════════════╝\033[0m"
    echo ""
    echo -e "\033[33m⚠  WARNUNG: Die gesamte Festplatte wird überschrieben!\033[0m"
    echo ""
}
