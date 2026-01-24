#!/bin/bash

# ============================================================================
# MCI COACHING OS - Gemeinsame Bibliothek
# ============================================================================
# Diese Datei enthält Hilfsfunktionen, die von allen Modulen verwendet werden.
# Sie wird am Anfang jedes Skripts eingebunden (source).
#
# Version: 0.9 BETA
# Datum: 23.01.2026
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist eine Bibliothek?
# ============================================================================
# In der Programmierung ist eine Bibliothek (Library) eine Sammlung von
# wiederverwendbaren Funktionen. Statt den gleichen Code mehrfach zu
# schreiben, definieren wir ihn einmal hier und nutzen ihn überall.
#
# Beispiel:
#   Statt in jedem Skript "echo -e '\033[32m...\033[0m'" zu schreiben,
#   rufen wir einfach "success 'Fertig!'" auf.
# ============================================================================

# Farb-Codes für Terminal-Ausgabe
readonly COLOR_RESET='\033[0m'
readonly COLOR_RED='\033[31m'
readonly COLOR_GREEN='\033[32m'
readonly COLOR_YELLOW='\033[33m'
readonly COLOR_BLUE='\033[34m'
readonly COLOR_MAGENTA='\033[35m'
readonly COLOR_CYAN='\033[36m'
readonly COLOR_BOLD='\033[1m'
readonly COLOR_DIM='\033[2m'

# ============================================================================
# MCI_MODE - Betriebsmodus
# ============================================================================
# MCI Coaching OS unterstützt drei Modi:
#   - beginner: Ausführliche Erklärungen für Schüler ab 14 Jahren
#   - admin: Minimale Ausgabe für erfahrene Nutzer
#   - auto: Vollautomatisch ohne Interaktion (CI/CD, Skripte)
#
# Priorität der Erkennung:
#   1. NON_INTERACTIVE=1 → auto (Rückwärtskompatibilität)
#   2. MCI_AUTO_BUILD=1  → auto (Rückwärtskompatibilität)
#   3. MCI_MODE direkt   → verwendet
#   4. Standard          → beginner
# ============================================================================

# Modus ermitteln (einmalig beim Laden der Bibliothek)
_detect_mci_mode() {
    # Rückwärtskompatibilität: NON_INTERACTIVE und MCI_AUTO_BUILD
    if [ "${NON_INTERACTIVE:-}" = "1" ] || [ "${MCI_AUTO_BUILD:-}" = "1" ]; then
        echo "auto"
        return
    fi

    # MCI_MODE direkt gesetzt
    if [ -n "${MCI_MODE:-}" ]; then
        case "${MCI_MODE}" in
            beginner|admin|auto)
                echo "${MCI_MODE}"
                return
                ;;
            *)
                echo "beginner"  # Fallback bei ungültigem Wert
                return
                ;;
        esac
    fi

    # Standard: beginner
    echo "beginner"
}

# Modus als globale Variable setzen
MCI_MODE="${MCI_MODE:-$(_detect_mci_mode)}"
export MCI_MODE

# Hilfsfunktion: Prüft ob wir im Anfängermodus sind
is_beginner_mode() {
    [ "${MCI_MODE}" = "beginner" ]
}

# Hilfsfunktion: Prüft ob wir im Admin-Modus sind
is_admin_mode() {
    [ "${MCI_MODE}" = "admin" ]
}

# Hilfsfunktion: Prüft ob wir im Auto-Modus sind
is_auto_mode() {
    [ "${MCI_MODE}" = "auto" ]
}

# Hilfsfunktion: Prüft ob interaktive Eingaben möglich sind
is_interactive() {
    ! is_auto_mode
}

# ============================================================================
# AUSGABE-FUNKTIONEN
# ============================================================================

# Erfolgreiche Nachricht (grün)
success() {
    echo -e "${COLOR_GREEN}✓ $*${COLOR_RESET}"
}

# Fehlermeldung (rot)
error() {
    echo -e "${COLOR_RED}✗ FEHLER: $*${COLOR_RESET}" >&2
}

# Warnung (gelb)
warn() {
    echo -e "${COLOR_YELLOW}⚠ WARNUNG: $*${COLOR_RESET}" >&2
}

# Info-Nachricht (blau)
info() {
    echo -e "${COLOR_BLUE}ℹ $*${COLOR_RESET}"
}

# Interaktive Eingabeaufforderung (grün, wartet auf Enter)
notify() {
    if is_interactive; then
        echo -en "${COLOR_GREEN}$*${COLOR_RESET}> "
        read -r
    else
        echo "$*"
    fi
}

# Erweiterte Benachrichtigung mit Modus-Unterstützung
# Im Anfängermodus: Ausführliche Erklärung anzeigen
# Im Admin-Modus: Nur kurze Nachricht
# Im Auto-Modus: Nur Log-Eintrag
notify_extended() {
    local short_msg="$1"
    local explanation="${2:-}"

    case "${MCI_MODE}" in
        beginner)
            echo -e "${COLOR_GREEN}▶ ${short_msg}${COLOR_RESET}"
            if [ -n "${explanation}" ]; then
                echo -e "${COLOR_DIM}  ℹ ${explanation}${COLOR_RESET}"
            fi
            if is_interactive; then
                echo -en "${COLOR_GREEN}  Drücke Enter zum Fortfahren...${COLOR_RESET}> "
                read -r
            fi
            ;;
        admin)
            echo -e "${COLOR_GREEN}▶ ${short_msg}${COLOR_RESET}"
            ;;
        auto)
            echo "${short_msg}"
            ;;
    esac
}

# Fehler mit Hilfetext für Anfänger
error_with_help() {
    local error_msg="$1"
    local help_text="${2:-}"
    local error_code="${3:-1}"

    echo -e "${COLOR_RED}✗ FEHLER: ${error_msg}${COLOR_RESET}" >&2

    if is_beginner_mode && [ -n "${help_text}" ]; then
        echo "" >&2
        echo -e "${COLOR_YELLOW}📚 HILFE FÜR SCHÜLER:${COLOR_RESET}" >&2
        echo -e "${COLOR_DIM}${help_text}${COLOR_RESET}" >&2
        echo "" >&2
    fi

    return "${error_code}"
}

# Zeigt Modus-Anzeige am Anfang
show_mode_indicator() {
    local mode_icon mode_name mode_color

    case "${MCI_MODE}" in
        beginner)
            mode_icon="🎓"
            mode_name="Anfängermodus"
            mode_color="${COLOR_CYAN}"
            ;;
        admin)
            mode_icon="⚡"
            mode_name="Admin-Modus"
            mode_color="${COLOR_YELLOW}"
            ;;
        auto)
            mode_icon="🤖"
            mode_name="Auto-Modus"
            mode_color="${COLOR_MAGENTA}"
            ;;
    esac

    echo -e "${mode_color}${mode_icon} ${mode_name}${COLOR_RESET}"
}

# ============================================================================
# BANNER UND ÜBERSCHRIFTEN
# ============================================================================

# Zeigt das MCI Coaching OS Banner
show_banner() {
    echo ""
    echo -e "${COLOR_BLUE}╔═══════════════════════════════════════════════════════════════╗${COLOR_RESET}"
    echo -e "${COLOR_BLUE}║${COLOR_RESET}      ${COLOR_BOLD}${COLOR_GREEN}MCI COACHING OS${COLOR_RESET} - Deutsche Bildungs-Distribution       ${COLOR_BLUE}║${COLOR_RESET}"
    echo -e "${COLOR_BLUE}║${COLOR_RESET}             Basierend auf Debian Testing + KDE Plasma 6        ${COLOR_BLUE}║${COLOR_RESET}"
    echo -e "${COLOR_BLUE}╚═══════════════════════════════════════════════════════════════╝${COLOR_RESET}"
    echo ""
}

# Zeigt eine Schritt-Überschrift
show_step() {
    local step_number="$1"
    local step_title="$2"
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    printf "║         SCHRITT %s: %-40s   ║\n" "$step_number" "$step_title"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
}

# ============================================================================
# INPUT-VALIDIERUNG (SICHERHEIT)
# ============================================================================
# FÜR SCHÜLER: Warum ist Input-Validierung wichtig?
# Benutzer-Eingaben können absichtlich oder versehentlich gefährlich sein.
# Ein Angreifer könnte z.B. versuchen, Befehle einzuschleusen.
# Deshalb prüfen wir ALLE Eingaben, bevor wir sie verwenden.
# ============================================================================

# Validiert einen Geräte-Pfad (z.B. /dev/sda)
# SICHERHEIT: Verhindert Path-Traversal und Command-Injection
validate_device_path() {
    local device="$1"

    # Nur erlaubte Zeichen: /dev/ gefolgt von Buchstaben/Zahlen
    if [[ ! "$device" =~ ^/dev/[a-z]+[0-9]*$ ]] && \
       [[ ! "$device" =~ ^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$ ]] && \
       [[ ! "$device" =~ ^/dev/mapper/[a-zA-Z0-9_-]+$ ]]; then
        error "Ungültiger Geräte-Pfad: $device"
        error "Erlaubt: /dev/sdX, /dev/nvmeXnY, /dev/mapper/name"
        return 1
    fi

    return 0
}

# Validiert einen Benutzernamen
# SICHERHEIT: Nur sichere Zeichen erlauben
validate_username() {
    local username="$1"

    # Nur Kleinbuchstaben, Zahlen, Unterstrich; 1-32 Zeichen
    if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
        error "Ungültiger Benutzername: $username"
        error "Erlaubt: Kleinbuchstaben, Zahlen, Unterstrich (1-32 Zeichen)"
        return 1
    fi

    # Reservierte Namen prüfen
    local reserved="root daemon bin sys sync games man lp mail news uucp proxy"
    if echo "$reserved" | grep -qw "$username"; then
        error "Reservierter Benutzername: $username"
        return 1
    fi

    return 0
}

# Validiert einen Hostnamen
# SICHERHEIT: RFC 1123 konform
validate_hostname() {
    local hostname="$1"

    # RFC 1123: Buchstaben, Zahlen, Bindestrich; 1-63 Zeichen
    if [[ ! "$hostname" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]]; then
        error "Ungültiger Hostname: $hostname"
        error "Erlaubt: Buchstaben, Zahlen, Bindestrich (1-63 Zeichen)"
        return 1
    fi

    return 0
}

# Validiert eine Passwort-Mindestlänge
# SICHERHEIT: Für Verschlüsselung mindestens 12 Zeichen empfohlen
validate_password_length() {
    local password="$1"
    local min_length="${2:-8}"

    if [ ${#password} -lt "$min_length" ]; then
        error "Passwort zu kurz: mindestens $min_length Zeichen erforderlich"
        return 1
    fi

    return 0
}

# Validiert ein LUKS-Verschlüsselungspasswort
# SICHERHEIT: Mindestens 12 Zeichen für ausreichende Entropie
validate_luks_password() {
    local password="$1"
    local min_length=12

    if [ ${#password} -lt "$min_length" ]; then
        error "LUKS-Passwort zu kurz: mindestens $min_length Zeichen erforderlich"
        error "Tipp: Verwende einen Satz wie 'MeinHundHeisst42Bello!'"
        return 1
    fi

    # Warnung bei schwachen Passwörtern (nur Buchstaben oder nur Zahlen)
    if [[ "$password" =~ ^[a-zA-Z]+$ ]]; then
        warn "LUKS-Passwort enthält nur Buchstaben - Zahlen/Sonderzeichen empfohlen"
    elif [[ "$password" =~ ^[0-9]+$ ]]; then
        warn "LUKS-Passwort enthält nur Zahlen - Buchstaben/Sonderzeichen empfohlen"
    fi

    return 0
}

# Validiert eine UUID
validate_uuid() {
    local uuid="$1"

    if [[ ! "$uuid" =~ ^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ ]]; then
        error "Ungültiges UUID-Format: $uuid"
        return 1
    fi

    return 0
}

# ============================================================================
# VALIDIERUNGS-FUNKTIONEN
# ============================================================================

# Prüft ob das Skript als root läuft
check_root() {
    if [ "$(id -u)" -ne 0 ]; then
        error "Dieses Skript muss als root ausgeführt werden!"
        echo "Tipp: Verwende 'sudo $0' oder wechsle zu root mit 'su -'"
        exit 1
    fi
}

# Prüft ob eine Variable gesetzt ist
require_var() {
    local var_name="$1"
    local var_value="${!var_name}"

    if [ -z "$var_value" ]; then
        error "Variable $var_name ist nicht gesetzt!"
        exit 2
    fi
}

# Prüft ob ein Befehl verfügbar ist
require_command() {
    local cmd="$1"

    if ! command -v "$cmd" &> /dev/null; then
        error "Befehl '$cmd' nicht gefunden!"
        echo "Installiere mit: apt install $cmd"
        exit 3
    fi
}

# Prüft ob eine Datei existiert
require_file() {
    local file="$1"

    if [ ! -f "$file" ]; then
        error "Datei '$file' nicht gefunden!"
        exit 4
    fi
}

# Prüft ob ein Verzeichnis existiert
require_dir() {
    local dir="$1"

    if [ ! -d "$dir" ]; then
        error "Verzeichnis '$dir' nicht gefunden!"
        exit 5
    fi
}

# ============================================================================
# DATEISYSTEM-FUNKTIONEN
# ============================================================================

# Wartet auf eine Gerätedatei
wait_for_device() {
    local device="$1"
    local timeout="${2:-30}"
    local count=0

    while [ ! -e "$device" ] && [ $count -lt $timeout ]; do
        echo "Warte auf $device... ($count/$timeout)"
        sleep 1
        count=$((count + 1))
    done

    if [ ! -e "$device" ]; then
        error "Timeout: $device nicht gefunden nach ${timeout}s"
        return 1
    fi

    return 0
}

# Prüft ob ein Pfad ein Mountpoint ist
is_mounted() {
    local path="$1"
    mountpoint -q "$path" 2>/dev/null
}

# Sicheres Unmount (auch bei busy)
safe_umount() {
    local path="$1"

    if is_mounted "$path"; then
        umount -R "$path" 2>/dev/null || \
        umount -Rl "$path" 2>/dev/null || \
        warn "Konnte $path nicht unmounten"
    fi
}

# ============================================================================
# CHROOT-FUNKTIONEN
# ============================================================================

# Führt einen Befehl im chroot aus
# SICHERHEIT: Mit Fehlerbehandlung und Logging
run_in_chroot() {
    local target="$1"
    shift

    if [ ! -d "$target" ]; then
        error "Chroot-Ziel '$target' existiert nicht!"
        return 1
    fi

    log "CHROOT: $*"
    if ! chroot "$target" "$@"; then
        local exit_code=$?
        error "Chroot-Befehl fehlgeschlagen (Exit: $exit_code): $*"
        return $exit_code
    fi
    return 0
}

# Führt ein Skript im chroot aus
# SICHERHEIT: Mit Cleanup und Fehlerbehandlung
run_script_in_chroot() {
    local target="$1"
    local script="$2"
    local result=0

    if [ ! -f "$script" ]; then
        error "Skript '$script' nicht gefunden!"
        return 1
    fi

    if [ ! -d "$target" ]; then
        error "Chroot-Ziel '$target' existiert nicht!"
        return 1
    fi

    cp "$script" "${target}/tmp/run_script.sh" || return 1
    chmod +x "${target}/tmp/run_script.sh" || return 1

    log "CHROOT-SCRIPT: $script"
    if ! chroot "$target" /bin/bash /tmp/run_script.sh; then
        result=$?
        error "Chroot-Skript fehlgeschlagen (Exit: $result): $script"
    fi

    rm -f "${target}/tmp/run_script.sh"
    return $result
}

# ============================================================================
# LOGGING-FUNKTIONEN
# ============================================================================

LOG_FILE="${LOG_FILE:-/var/log/mci-installer.log}"

# Initialisiert das Log
init_log() {
    mkdir -p "$(dirname "$LOG_FILE")"
    echo "=== MCI Coaching OS Installation ===" > "$LOG_FILE"
    echo "Gestartet: $(date)" >> "$LOG_FILE"
    echo "=====================================" >> "$LOG_FILE"
}

# Schreibt ins Log
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

# Schreibt Befehl und Ausgabe ins Log
# SICHERHEIT: Führt Befehle OHNE eval aus (keine Shell-Injection möglich)
log_cmd() {
    log "BEFEHL: $*"
    "$@" 2>&1 | tee -a "$LOG_FILE"
    return "${PIPESTATUS[0]}"
}

# ============================================================================
# FORTSCHRITTS-ANZEIGE
# ============================================================================

# Einfache Fortschrittsanzeige
show_progress() {
    local current="$1"
    local total="$2"
    local width=50
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))

    printf "\r["
    printf "%${filled}s" | tr ' ' '█'
    printf "%${empty}s" | tr ' ' '░'
    printf "] %3d%%" $percent

    if [ $current -eq $total ]; then
        echo ""
    fi
}

# ============================================================================
# MODUL-LADEN
# ============================================================================

# Lädt ein Modul aus dem modules-Verzeichnis
load_module() {
    local module_name="$1"
    local module_dir="${SCRIPT_DIR}/modules"
    local module_file="${module_dir}/${module_name}.sh"

    if [ ! -f "$module_file" ]; then
        error "Modul '$module_name' nicht gefunden in $module_dir"
        return 1
    fi

    # shellcheck source=/dev/null  # Module werden dynamisch geladen
    source "$module_file"
    log "Modul geladen: $module_name"
}

# ============================================================================
# CLEANUP
# ============================================================================

# Räumt temporäre Dateien auf
cleanup_temp() {
    rm -f /tmp/passwd /tmp/*.sh 2>/dev/null
    log "Temporäre Dateien aufgeräumt"
}

# Wird bei Skript-Ende aufgerufen
on_exit() {
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        error "Installation mit Fehlercode $exit_code beendet"
        log "FEHLER: Exit-Code $exit_code"
    fi
    cleanup_temp
}

# Exit-Handler registrieren
trap on_exit EXIT
