#!/bin/bash

# ============================================================================
# MCI COACHING OS - Fortschritts- und Achievement-System
# ============================================================================
# Diese Datei enthält Gamification-Funktionen für den Anfängermodus.
# Schüler können Achievements freischalten und XP sammeln!
#
# Version: 1.0
# Datum: 24.01.2026
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Gamification?
# ============================================================================
# Gamification macht Lernen spielerisch! Du verdienst:
#   - Achievements: Besondere Auszeichnungen für Meilensteine
#   - XP (Erfahrungspunkte): Sammle Punkte und steige im Level auf
#   - Level: Je mehr du lernst, desto höher dein Level!
#
# Das motiviert und zeigt dir, was du schon alles gelernt hast.
# ============================================================================

# Pfad zur Bibliothek ermitteln
PROGRESS_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Common-Bibliothek laden (falls noch nicht geladen)
if ! declare -f is_beginner_mode &>/dev/null; then
    source "${PROGRESS_LIB_DIR}/common.sh"
fi

# ============================================================================
# KONFIGURATION
# ============================================================================

# Verzeichnis für Fortschrittsdaten
PROGRESS_DIR="${HOME}/.mci-coaching-os"
ACHIEVEMENTS_FILE="${PROGRESS_DIR}/achievements.txt"
XP_FILE="${PROGRESS_DIR}/xp.txt"
STATS_FILE="${PROGRESS_DIR}/stats.txt"

# XP pro Level (exponentiell steigend)
XP_PER_LEVEL=100

# ============================================================================
# INITIALISIERUNG
# ============================================================================

# Initialisiert das Fortschrittssystem
init_progress_system() {
    # Verzeichnis erstellen
    mkdir -p "${PROGRESS_DIR}"

    # Dateien erstellen falls nicht vorhanden
    touch "${ACHIEVEMENTS_FILE}" 2>/dev/null || true
    touch "${XP_FILE}" 2>/dev/null || true
    touch "${STATS_FILE}" 2>/dev/null || true

    # Initiale XP setzen falls leer
    if [ ! -s "${XP_FILE}" ]; then
        echo "0" > "${XP_FILE}" 2>/dev/null || true
    fi

    # Statistiken initialisieren
    if [ ! -s "${STATS_FILE}" ]; then
        cat > "${STATS_FILE}" 2>/dev/null << EOF || true
install_count=0
first_install_date=
last_install_date=
total_time=0
explanations_read=0
EOF
    fi
}

# ============================================================================
# ACHIEVEMENT-DEFINITIONEN
# ============================================================================

# Alle verfügbaren Achievements
# Format: ID|Emoji|Name|Beschreibung|XP
declare -A ACHIEVEMENTS
ACHIEVEMENTS=(
    ["first_boot"]="🌟|Erster Start|Das Installationsprogramm zum ersten Mal gestartet|10"
    ["first_install"]="🎉|Erste Installation|Deine erste MCI Coaching OS Installation abgeschlossen|50"
    ["encryption_hero"]="🔐|Verschlüsselungs-Held|Installation mit LUKS-Verschlüsselung durchgeführt|30"
    ["patient_learner"]="📚|Geduldiger Lerner|10 Erklärungen im Anfängermodus gelesen|25"
    ["speed_demon"]="⚡|Geschwindigkeitsdämon|Installation in weniger als 30 Minuten abgeschlossen|40"
    ["five_installs"]="🏅|Installations-Profi|5 erfolgreiche Installationen durchgeführt|100"
    ["ten_installs"]="🏆|Installations-Meister|10 erfolgreiche Installationen durchgeführt|200"
    ["explorer"]="🔍|Entdecker|Alle Menüpunkte mindestens einmal besucht|20"
    ["customizer"]="🎨|Anpasser|Einstellungen im Menü geändert|15"
    ["helper"]="🤝|Helfer|Die Anleitung vollständig gelesen|15"
)

# ============================================================================
# XP-SYSTEM
# ============================================================================

# Aktuelle XP abrufen
get_xp() {
    if [ -f "${XP_FILE}" ]; then
        cat "${XP_FILE}" 2>/dev/null || echo "0"
    else
        echo "0"
    fi
}

# XP hinzufügen
award_xp() {
    local amount="$1"
    local reason="${2:-}"

    # Im Auto-Modus keine XP
    if is_auto_mode; then
        return 0
    fi

    local current_xp
    current_xp=$(get_xp)
    local new_xp=$((current_xp + amount))

    echo "${new_xp}" > "${XP_FILE}" 2>/dev/null || true

    # Benachrichtigung (nur im Anfängermodus)
    if is_beginner_mode && [ -n "$reason" ]; then
        echo -e "${COLOR_GREEN}✨ +${amount} XP${COLOR_RESET} ${COLOR_DIM}(${reason})${COLOR_RESET}"
    fi

    # Level-Up prüfen
    check_level_up "$current_xp" "$new_xp"
}

# Aktuelles Level berechnen
get_level() {
    local xp
    xp=$(get_xp)
    local level=$((xp / XP_PER_LEVEL + 1))
    echo "$level"
}

# XP bis zum nächsten Level
get_xp_to_next_level() {
    local xp
    xp=$(get_xp)
    local current_level
    current_level=$(get_level)
    local xp_for_next_level=$((current_level * XP_PER_LEVEL))
    local remaining=$((xp_for_next_level - xp))
    echo "$remaining"
}

# Level-Up prüfen und anzeigen
check_level_up() {
    local old_xp="$1"
    local new_xp="$2"

    local old_level=$((old_xp / XP_PER_LEVEL + 1))
    local new_level=$((new_xp / XP_PER_LEVEL + 1))

    if [ "$new_level" -gt "$old_level" ]; then
        show_level_up "$new_level"
    fi
}

# Level-Up Nachricht anzeigen
show_level_up() {
    local new_level="$1"

    # Im Auto-Modus nichts anzeigen
    if is_auto_mode; then
        return 0
    fi

    echo ""
    echo -e "${COLOR_YELLOW}╔════════════════════════════════════════════════════════════════╗${COLOR_RESET}"
    echo -e "${COLOR_YELLOW}║${COLOR_RESET}  ${COLOR_BOLD}🎊 LEVEL UP! 🎊${COLOR_RESET}                                            ${COLOR_YELLOW}║${COLOR_RESET}"
    echo -e "${COLOR_YELLOW}╠════════════════════════════════════════════════════════════════╣${COLOR_RESET}"
    echo -e "${COLOR_YELLOW}║${COLOR_RESET}  Du hast ${COLOR_BOLD}Level ${new_level}${COLOR_RESET} erreicht!                                    ${COLOR_YELLOW}║${COLOR_RESET}"
    echo -e "${COLOR_YELLOW}║${COLOR_RESET}  Weiter so! 💪                                                 ${COLOR_YELLOW}║${COLOR_RESET}"
    echo -e "${COLOR_YELLOW}╚════════════════════════════════════════════════════════════════╝${COLOR_RESET}"
    echo ""

    # Kurze Pause damit der Nutzer es sehen kann
    sleep 2
}

# ============================================================================
# ACHIEVEMENTS
# ============================================================================

# Prüft ob ein Achievement bereits freigeschaltet ist
has_achievement() {
    local achievement_id="$1"

    if [ -f "${ACHIEVEMENTS_FILE}" ]; then
        grep -q "^${achievement_id}$" "${ACHIEVEMENTS_FILE}" 2>/dev/null
        return $?
    fi

    return 1
}

# Achievement freischalten
unlock_achievement() {
    local achievement_id="$1"

    # Prüfen ob bereits freigeschaltet
    if has_achievement "$achievement_id"; then
        return 0
    fi

    # Prüfen ob Achievement existiert
    if [ -z "${ACHIEVEMENTS[$achievement_id]:-}" ]; then
        return 1
    fi

    # Achievement speichern
    echo "$achievement_id" >> "${ACHIEVEMENTS_FILE}" 2>/dev/null || true

    # Achievement-Daten parsen
    IFS='|' read -r emoji name description xp <<< "${ACHIEVEMENTS[$achievement_id]}"

    # Benachrichtigung anzeigen
    show_achievement_notification "$emoji" "$name" "$description"

    # XP vergeben
    award_xp "$xp" "Achievement: $name"

    return 0
}

# Achievement-Benachrichtigung anzeigen
show_achievement_notification() {
    local emoji="$1"
    local name="$2"
    local description="$3"

    # Im Auto-Modus nichts anzeigen
    if is_auto_mode; then
        return 0
    fi

    echo ""
    echo -e "${COLOR_GREEN}╔═══════════════════════════════════════════════════════════════╗${COLOR_RESET}"
    echo -e "${COLOR_GREEN}║${COLOR_RESET}  ${COLOR_BOLD}🏆 ACHIEVEMENT FREIGESCHALTET! 🏆${COLOR_RESET}                          ${COLOR_GREEN}║${COLOR_RESET}"
    echo -e "${COLOR_GREEN}╠═══════════════════════════════════════════════════════════════╣${COLOR_RESET}"
    echo -e "${COLOR_GREEN}║${COLOR_RESET}  ${emoji} ${COLOR_BOLD}${name}${COLOR_RESET}$(printf ' %.0s' $(seq 1 $((42 - ${#name}))))${COLOR_GREEN}║${COLOR_RESET}"
    echo -e "${COLOR_GREEN}║${COLOR_RESET}  ${description}$(printf ' %.0s' $(seq 1 $((57 - ${#description}))))${COLOR_GREEN}║${COLOR_RESET}"
    echo -e "${COLOR_GREEN}╚═══════════════════════════════════════════════════════════════╝${COLOR_RESET}"
    echo ""

    # Kurze Pause
    sleep 2
}

# ============================================================================
# ACHIEVEMENTS-MENÜ
# ============================================================================

# Zeigt alle Achievements an
show_achievements_menu() {
    init_progress_system

    # Prüfen ob whiptail verfügbar ist
    if ! command -v whiptail &> /dev/null; then
        show_achievements_terminal
        return 0
    fi

    local unlocked_count=0
    local total_count=${#ACHIEVEMENTS[@]}
    local content=""
    local xp
    xp=$(get_xp)
    local level
    level=$(get_level)
    local xp_to_next
    xp_to_next=$(get_xp_to_next_level)

    # Header
    content="
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Level: ${level}   |   XP: ${xp}   |   Bis zum nächsten Level: ${xp_to_next}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

ACHIEVEMENTS:
"

    # Alle Achievements durchgehen
    for id in "${!ACHIEVEMENTS[@]}"; do
        IFS='|' read -r emoji name description xp_value <<< "${ACHIEVEMENTS[$id]}"

        if has_achievement "$id"; then
            content="${content}
  ✅ ${emoji} ${name}
     ${description} (+${xp_value} XP)
"
            unlocked_count=$((unlocked_count + 1))
        else
            content="${content}
  🔒 ${emoji} ${name}
     ${description} (+${xp_value} XP)
"
        fi
    done

    content="${content}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Freigeschaltet: ${unlocked_count} / ${total_count}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
"

    whiptail --title "🏆 Dein Fortschritt" --scrolltext --msgbox "$content" 30 70
}

# Terminal-Variante der Achievement-Anzeige
show_achievements_terminal() {
    init_progress_system

    local unlocked_count=0
    local total_count=${#ACHIEVEMENTS[@]}
    local xp
    xp=$(get_xp)
    local level
    level=$(get_level)

    echo ""
    echo -e "${COLOR_BOLD}╔════════════════════════════════════════════════════════════════╗${COLOR_RESET}"
    echo -e "${COLOR_BOLD}║                    🏆 DEIN FORTSCHRITT 🏆                       ║${COLOR_RESET}"
    echo -e "${COLOR_BOLD}╠════════════════════════════════════════════════════════════════╣${COLOR_RESET}"
    echo -e "${COLOR_BOLD}║${COLOR_RESET}  Level: ${level}   |   XP: ${xp}                                       ${COLOR_BOLD}║${COLOR_RESET}"
    echo -e "${COLOR_BOLD}╚════════════════════════════════════════════════════════════════╝${COLOR_RESET}"
    echo ""
    echo "ACHIEVEMENTS:"
    echo ""

    for id in "${!ACHIEVEMENTS[@]}"; do
        IFS='|' read -r emoji name description xp_value <<< "${ACHIEVEMENTS[$id]}"

        if has_achievement "$id"; then
            echo -e "  ${COLOR_GREEN}✅ ${emoji} ${name}${COLOR_RESET}"
            echo -e "     ${COLOR_DIM}${description} (+${xp_value} XP)${COLOR_RESET}"
            unlocked_count=$((unlocked_count + 1))
        else
            echo -e "  ${COLOR_DIM}🔒 ${emoji} ${name}${COLOR_RESET}"
            echo -e "     ${COLOR_DIM}${description}${COLOR_RESET}"
        fi
        echo ""
    done

    echo "Freigeschaltet: ${unlocked_count} / ${total_count}"
    echo ""
}

# ============================================================================
# FORTSCHRITTSBALKEN
# ============================================================================

# Zeigt Fortschrittsbalken mit Schritt-Info
show_step_progress() {
    local current="$1"
    local total="$2"
    local step_name="${3:-}"

    local width=50
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))

    if [ -n "$step_name" ]; then
        echo -e "\n${COLOR_BOLD}Schritt ${current} von ${total}: ${step_name}${COLOR_RESET}"
    fi

    printf "["
    printf "${COLOR_GREEN}%${filled}s${COLOR_RESET}" | tr ' ' '█'
    printf "%${empty}s" | tr ' ' '░'
    printf "]  %3d%%\n\n" $percent
}

# ============================================================================
# STATISTIKEN
# ============================================================================

# Statistik-Wert lesen
get_stat() {
    local stat_name="$1"

    if [ -f "${STATS_FILE}" ]; then
        grep "^${stat_name}=" "${STATS_FILE}" 2>/dev/null | cut -d'=' -f2 || echo ""
    else
        echo ""
    fi
}

# Statistik-Wert setzen
set_stat() {
    local stat_name="$1"
    local value="$2"

    if [ -f "${STATS_FILE}" ]; then
        # Existierende Zeile ersetzen oder hinzufügen
        if grep -q "^${stat_name}=" "${STATS_FILE}" 2>/dev/null; then
            sed -i "s/^${stat_name}=.*/${stat_name}=${value}/" "${STATS_FILE}" 2>/dev/null || true
        else
            echo "${stat_name}=${value}" >> "${STATS_FILE}" 2>/dev/null || true
        fi
    fi
}

# Statistik-Wert erhöhen
increment_stat() {
    local stat_name="$1"
    local amount="${2:-1}"

    local current
    current=$(get_stat "$stat_name")
    current=${current:-0}

    local new_value=$((current + amount))
    set_stat "$stat_name" "$new_value"

    echo "$new_value"
}

# Installation starten (für Statistik-Tracking)
track_install_start() {
    init_progress_system
    set_stat "install_start_time" "$(date +%s)"

    # Erstes Mal? Achievement!
    if [ -z "$(get_stat 'first_install_date')" ]; then
        set_stat "first_install_date" "$(date +%Y-%m-%d)"
        unlock_achievement "first_boot"
    fi
}

# Installation abgeschlossen (für Statistik-Tracking)
track_install_complete() {
    local encryption_used="${1:-false}"

    init_progress_system

    # Installationszähler erhöhen
    local count
    count=$(increment_stat "install_count")

    # Letztes Installationsdatum
    set_stat "last_install_date" "$(date +%Y-%m-%d)"

    # Zeit berechnen
    local start_time
    start_time=$(get_stat "install_start_time")
    if [ -n "$start_time" ]; then
        local end_time
        end_time=$(date +%s)
        local duration=$((end_time - start_time))

        # Gesamtzeit aktualisieren
        increment_stat "total_time" "$duration"

        # Speed Demon Achievement (unter 30 Minuten = 1800 Sekunden)
        if [ "$duration" -lt 1800 ]; then
            unlock_achievement "speed_demon"
        fi
    fi

    # Achievements prüfen
    unlock_achievement "first_install"

    if [ "$encryption_used" = "true" ]; then
        unlock_achievement "encryption_hero"
    fi

    if [ "$count" -ge 5 ]; then
        unlock_achievement "five_installs"
    fi

    if [ "$count" -ge 10 ]; then
        unlock_achievement "ten_installs"
    fi

    # XP für erfolgreiche Installation
    award_xp 25 "Installation abgeschlossen"
}

# Erklärung gelesen (für Statistik-Tracking)
track_explanation_read() {
    init_progress_system

    local count
    count=$(increment_stat "explanations_read")

    # Achievement bei 10 gelesenen Erklärungen
    if [ "$count" -ge 10 ]; then
        unlock_achievement "patient_learner"
    fi

    # XP für Lesen
    award_xp 1 "Erklärung gelesen"
}

# Menüpunkt besucht (für Statistik-Tracking)
track_menu_visit() {
    local menu_item="$1"

    init_progress_system

    # Besuchte Menüpunkte speichern
    local visited
    visited=$(get_stat "visited_menus")
    # Prüfen ob menu_item bereits in visited enthalten ist (Substring-Check)
    if [[ ! "$visited" == *"$menu_item"* ]]; then
        set_stat "visited_menus" "${visited},${menu_item}"

        # Prüfen ob alle wichtigen Menüpunkte besucht wurden
        if [[ "$visited" == *"install"* ]] && \
           [[ "$visited" == *"mode"* ]] && \
           [[ "$visited" == *"guide"* ]] && \
           [[ "$visited" == *"settings"* ]]; then
            unlock_achievement "explorer"
        fi
    fi
}

# Einstellung geändert
track_setting_changed() {
    unlock_achievement "customizer"
    award_xp 5 "Einstellung angepasst"
}

# Anleitung gelesen
track_guide_read() {
    unlock_achievement "helper"
    award_xp 10 "Anleitung gelesen"
}
