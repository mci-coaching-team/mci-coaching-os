#!/bin/bash

# ============================================================================
# MCI COACHING OS - Anfängermodus-Bibliothek
# ============================================================================
# Diese Datei enthält Funktionen für den Anfängermodus.
# Der Anfängermodus zeigt ausführliche Erklärungen für Schüler ab 14 Jahren.
#
# Version: 1.0
# Datum: 24.01.2026
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist der Anfängermodus?
# ============================================================================
# Der Anfängermodus hilft dir, Linux zu verstehen:
#   - Jeder Schritt wird erklärt (was passiert und warum)
#   - Fachbegriffe werden in einfacher Sprache erklärt
#   - Bei kritischen Aktionen wirst du um Bestätigung gebeten
#   - Du sammelst Achievements und XP für deinen Lernfortschritt!
#
# Wenn du schon Erfahrung hast, kannst du in den Admin-Modus wechseln.
# ============================================================================

# Pfad zur Bibliothek ermitteln
BEGINNER_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Common-Bibliothek laden (falls noch nicht geladen)
if ! declare -f is_beginner_mode &>/dev/null; then
    source "${BEGINNER_LIB_DIR}/common.sh"
fi

# ============================================================================
# TERMINAL-BOXEN
# ============================================================================

# Zeigt eine "FÜR SCHÜLER" Erklärungsbox im Terminal
# Nur im Anfängermodus sichtbar
show_student_box() {
    local title="$1"
    local content="$2"
    local box_width="${3:-68}"

    # Nur im Anfängermodus anzeigen
    if ! is_beginner_mode; then
        return 0
    fi

    # Oberer Rahmen
    echo ""
    echo -e "${COLOR_CYAN}╔$(printf '═%.0s' $(seq 1 $box_width))╗${COLOR_RESET}"
    echo -e "${COLOR_CYAN}║${COLOR_RESET} ${COLOR_BOLD}📚 FÜR SCHÜLER: ${title}${COLOR_RESET}$(printf ' %.0s' $(seq 1 $((box_width - ${#title} - 17))))${COLOR_CYAN}║${COLOR_RESET}"
    echo -e "${COLOR_CYAN}╠$(printf '═%.0s' $(seq 1 $box_width))╣${COLOR_RESET}"

    # Inhalt zeilenweise ausgeben
    while IFS= read -r line; do
        local visible_length=${#line}
        local padding=$((box_width - visible_length - 1))
        if [ "$padding" -lt 0 ]; then
            padding=0
        fi
        echo -e "${COLOR_CYAN}║${COLOR_RESET} ${line}$(printf ' %.0s' $(seq 1 "$padding"))${COLOR_CYAN}║${COLOR_RESET}"
    done <<< "$content"

    # Unterer Rahmen
    echo -e "${COLOR_CYAN}╚$(printf '═%.0s' $(seq 1 $box_width))╝${COLOR_RESET}"
    echo ""
}

# Zeigt eine Erklärungsbox mit whiptail (Dialog)
show_explanation_dialog() {
    local title="$1"
    local content="$2"

    # Nur im Anfängermodus anzeigen
    if ! is_beginner_mode; then
        return 0
    fi

    # Prüfen ob whiptail verfügbar ist
    if ! command -v whiptail &> /dev/null; then
        # Fallback auf Terminal-Box
        show_student_box "$title" "$content"
        return 0
    fi

    whiptail --title "📚 $title" --scrolltext --msgbox "$content" 20 75
}

# ============================================================================
# BESTÄTIGUNGEN
# ============================================================================

# Fragt vor kritischen Schritten um Bestätigung
# Gibt 0 zurück bei Ja, 1 bei Nein
confirm_step() {
    local step_name="$1"
    local warning="${2:-}"
    local explanation="${3:-}"

    # Im Auto-Modus immer fortfahren
    if is_auto_mode; then
        return 0
    fi

    # Im Admin-Modus kurze Bestätigung
    if is_admin_mode; then
        echo -en "${COLOR_YELLOW}⚠ ${step_name} - Fortfahren? [j/N]: ${COLOR_RESET}"
        read -r answer
        [[ "$answer" =~ ^[JjYy]$ ]]
        return $?
    fi

    # Im Anfängermodus ausführliche Erklärung
    if command -v whiptail &> /dev/null; then
        local message="$step_name"

        if [ -n "$warning" ]; then
            message="${message}\n\n⚠️  WARNUNG:\n${warning}"
        fi

        if [ -n "$explanation" ]; then
            message="${message}\n\n📚 ERKLÄRUNG:\n${explanation}"
        fi

        message="${message}\n\nMöchtest du fortfahren?"

        whiptail --title "Bestätigung erforderlich" \
            --yesno "$message" 20 70

        return $?
    else
        # Fallback ohne whiptail
        echo ""
        echo -e "${COLOR_YELLOW}╔════════════════════════════════════════════════════════════════╗${COLOR_RESET}"
        echo -e "${COLOR_YELLOW}║  BESTÄTIGUNG ERFORDERLICH                                      ║${COLOR_RESET}"
        echo -e "${COLOR_YELLOW}╚════════════════════════════════════════════════════════════════╝${COLOR_RESET}"
        echo ""
        echo -e "${COLOR_BOLD}${step_name}${COLOR_RESET}"

        if [ -n "$warning" ]; then
            echo ""
            echo -e "${COLOR_RED}⚠️  WARNUNG: ${warning}${COLOR_RESET}"
        fi

        if [ -n "$explanation" ]; then
            echo ""
            echo -e "${COLOR_BLUE}📚 ERKLÄRUNG: ${explanation}${COLOR_RESET}"
        fi

        echo ""
        echo -en "${COLOR_GREEN}Fortfahren? [j/N]: ${COLOR_RESET}"
        read -r answer
        [[ "$answer" =~ ^[JjYy]$ ]]
        return $?
    fi
}

# ============================================================================
# PAUSEN UND HINWEISE
# ============================================================================

# Kurze Pause zwischen Schritten (nur im Anfängermodus)
beginner_pause() {
    local message="${1:-Einen Moment...}"
    local seconds="${2:-2}"

    # Nur im Anfängermodus pausieren
    if ! is_beginner_mode; then
        return 0
    fi

    echo -e "${COLOR_DIM}⏳ ${message}${COLOR_RESET}"
    sleep "$seconds"
}

# Zeigt einen Befehl mit Erklärung an
show_command_hint() {
    local command="$1"
    local explanation="$2"

    # Nur im Anfängermodus anzeigen
    if ! is_beginner_mode; then
        return 0
    fi

    echo ""
    echo -e "${COLOR_BOLD}💻 BEFEHL:${COLOR_RESET} ${COLOR_GREEN}${command}${COLOR_RESET}"
    echo -e "${COLOR_DIM}   ${explanation}${COLOR_RESET}"
    echo ""
}

# ============================================================================
# WILLKOMMENSNACHRICHTEN
# ============================================================================

# Zeigt die Willkommensnachricht für den Anfängermodus
show_beginner_welcome() {
    if ! is_beginner_mode; then
        return 0
    fi

    if command -v whiptail &> /dev/null; then
        whiptail --title "🎓 Willkommen im Anfängermodus!" \
            --msgbox "
╔════════════════════════════════════════════════════════════════════╗
║                                                                     ║
║               🎓 ANFÄNGERMODUS AKTIVIERT 🎓                        ║
║                                                                     ║
╠════════════════════════════════════════════════════════════════════╣
║                                                                     ║
║  Was bedeutet das für dich?                                        ║
║  ─────────────────────────                                         ║
║                                                                     ║
║  • Jeder Schritt wird ausführlich erklärt                          ║
║  • Du siehst blaue 'FÜR SCHÜLER' Boxen mit Hintergrundwissen       ║
║  • Vor wichtigen Aktionen wirst du um Bestätigung gebeten          ║
║  • Du kannst Achievements freischalten und XP sammeln!             ║
║                                                                     ║
║  Tipps:                                                             ║
║  ───────                                                            ║
║  • Lies die Erklärungen aufmerksam durch                           ║
║  • Frage nach, wenn du etwas nicht verstehst                       ║
║  • Du kannst jederzeit in den Admin-Modus wechseln                 ║
║                                                                     ║
║  Viel Erfolg bei deiner Linux-Installation!                        ║
║                                                                     ║
╚════════════════════════════════════════════════════════════════════╝
" 26 76
    else
        echo ""
        echo -e "${COLOR_CYAN}╔════════════════════════════════════════════════════════════════╗${COLOR_RESET}"
        echo -e "${COLOR_CYAN}║${COLOR_RESET}               ${COLOR_BOLD}🎓 ANFÄNGERMODUS AKTIVIERT 🎓${COLOR_RESET}                ${COLOR_CYAN}║${COLOR_RESET}"
        echo -e "${COLOR_CYAN}╚════════════════════════════════════════════════════════════════╝${COLOR_RESET}"
        echo ""
        echo "Im Anfängermodus erhältst du ausführliche Erklärungen zu jedem Schritt."
        echo "Blaue Boxen zeigen dir wichtiges Hintergrundwissen."
        echo ""
    fi
}

# ============================================================================
# LERN-TIPPS
# ============================================================================

# Zeigt einen Lern-Tipp an (zufällig oder nach ID)
show_learning_tip() {
    local tip_id="${1:-}"

    # Nur im Anfängermodus anzeigen
    if ! is_beginner_mode; then
        return 0
    fi

    local tips=(
        "Linux ist ein freies Betriebssystem - du kannst den Quellcode anschauen und verändern!"
        "Die Tastenkombination Strg+C bricht laufende Befehle ab."
        "Mit der Pfeil-nach-oben-Taste holst du den letzten Befehl zurück."
        "Tab-Vervollständigung spart Zeit: Tippe die ersten Buchstaben und drücke Tab!"
        "sudo bedeutet 'super user do' - damit führst du Befehle als Administrator aus."
        "Die man-Seiten (z.B. 'man ls') zeigen dir Hilfe zu Befehlen."
        "Btrfs-Snapshots sind wie Spielstände - du kannst jederzeit zurückkehren!"
        "LUKS-Verschlüsselung schützt deine Daten, falls jemand deinen Computer stiehlt."
        "KDE Plasma ist nur einer von vielen Linux-Desktops - es gibt auch GNOME, XFCE und andere."
        "Open Source bedeutet: Du darfst den Code lesen, verändern und teilen!"
    )

    local tip
    if [ -n "$tip_id" ] && [ "$tip_id" -lt "${#tips[@]}" ]; then
        tip="${tips[$tip_id]}"
    else
        # Zufälligen Tipp wählen
        tip="${tips[$RANDOM % ${#tips[@]}]}"
    fi

    echo ""
    echo -e "${COLOR_YELLOW}💡 TIPP: ${tip}${COLOR_RESET}"
    echo ""
}

# ============================================================================
# FORTSCHRITTSANZEIGE MIT ERKLÄRUNG
# ============================================================================

# Zeigt Fortschrittsbalken mit Schritt-Info (erweiterte Version)
show_step_progress_explained() {
    local current="$1"
    local total="$2"
    local step_name="$3"
    local explanation="${4:-}"

    local width=50
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))

    echo ""
    echo -e "${COLOR_BOLD}Schritt ${current} von ${total}: ${step_name}${COLOR_RESET}"

    # Fortschrittsbalken
    printf "["
    printf "${COLOR_GREEN}%${filled}s${COLOR_RESET}" | tr ' ' '█'
    printf "%${empty}s" | tr ' ' '░'
    printf "] %3d%%\n" $percent

    # Erklärung im Anfängermodus
    if is_beginner_mode && [ -n "$explanation" ]; then
        echo -e "${COLOR_DIM}ℹ ${explanation}${COLOR_RESET}"
    fi
    echo ""
}

# ============================================================================
# FEHLER-ERKLÄRUNGEN
# ============================================================================

# Zeigt einen Fehler mit Lösungsvorschlag für Anfänger
show_error_with_solution() {
    local error_msg="$1"
    local solution="$2"
    local technical="${3:-}"

    echo ""
    echo -e "${COLOR_RED}╔════════════════════════════════════════════════════════════════╗${COLOR_RESET}"
    echo -e "${COLOR_RED}║  ✗ FEHLER                                                      ║${COLOR_RESET}"
    echo -e "${COLOR_RED}╚════════════════════════════════════════════════════════════════╝${COLOR_RESET}"
    echo ""
    echo -e "${COLOR_RED}${error_msg}${COLOR_RESET}"
    echo ""

    if is_beginner_mode; then
        echo -e "${COLOR_GREEN}📚 LÖSUNGSVORSCHLAG:${COLOR_RESET}"
        echo -e "${solution}"
        echo ""

        if [ -n "$technical" ]; then
            echo -e "${COLOR_DIM}Technische Details: ${technical}${COLOR_RESET}"
            echo ""
        fi
    fi
}

# ============================================================================
# GLOSSAR / BEGRIFFSERKLÄRUNGEN
# ============================================================================

# Erklärt einen Fachbegriff (nur im Anfängermodus)
explain_term() {
    local term="$1"

    # Nur im Anfängermodus
    if ! is_beginner_mode; then
        return 0
    fi

    local explanation=""

    case "$term" in
        partition|partitionierung)
            explanation="Eine Partition ist ein Abschnitt auf einer Festplatte. Stell dir vor, deine Festplatte ist ein Schrank - Partitionen sind die Schubladen."
            ;;
        luks|verschlüsselung)
            explanation="LUKS verschlüsselt deine Festplatte. Ohne Passwort sind die Daten unlesbar - wie ein Tresor!"
            ;;
        btrfs)
            explanation="Btrfs ist ein modernes Dateisystem mit Snapshots. Du kannst jederzeit zu einem früheren Zustand zurückkehren."
            ;;
        debootstrap)
            explanation="Debootstrap installiert ein minimales Debian-System. Es lädt nur die nötigsten Pakete herunter."
            ;;
        kernel)
            explanation="Der Kernel ist das Herzstück von Linux. Er verwaltet die Hardware und ermöglicht Programmen zu laufen."
            ;;
        chroot)
            explanation="Chroot ('change root') lässt uns in ein anderes Linux-System 'hineinschauen' und dort Befehle ausführen."
            ;;
        efi|uefi)
            explanation="UEFI ist die moderne Firmware deines Computers - sie startet das Betriebssystem."
            ;;
        tpm)
            explanation="TPM ist ein Sicherheitschip in deinem Computer. Er kann Verschlüsselungsschlüssel sicher aufbewahren."
            ;;
        apt)
            explanation="APT ist der Paketmanager von Debian. Er installiert und aktualisiert Programme automatisch."
            ;;
        *)
            explanation="Keine Erklärung für '$term' verfügbar."
            ;;
    esac

    echo -e "${COLOR_CYAN}📖 ${term}: ${explanation}${COLOR_RESET}"
}
