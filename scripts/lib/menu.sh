#!/bin/bash

# ============================================================================
# MCI COACHING OS - Menü-Bibliothek
# ============================================================================
# Diese Datei enthält Funktionen für das interaktive Hauptmenü.
# Das Menü wird mit whiptail angezeigt (Text-basierte Dialoge im Terminal).
#
# Version: 1.0
# Datum: 24.01.2026
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist ein Menü-System?
# ============================================================================
# Ein Menü macht Programme benutzerfreundlich. Statt Befehle zu tippen,
# wählst du einfach aus einer Liste aus. Das ist wie bei einem Restaurant-
# Menü: Du siehst alle Optionen und wählst, was du möchtest.
#
# Whiptail ist ein spezielles Programm, das diese Menüs im Terminal
# anzeigt - mit Farben, Rahmen und Tastatursteuerung.
# ============================================================================

# Pfad zur Bibliothek ermitteln
MENU_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Common-Bibliothek laden (falls noch nicht geladen)
if ! declare -f is_beginner_mode &>/dev/null; then
    source "${MENU_LIB_DIR}/common.sh"
fi

# ============================================================================
# WHIPTAIL-PRÜFUNG
# ============================================================================

# Prüft ob whiptail verfügbar ist
check_whiptail() {
    if ! command -v whiptail &> /dev/null; then
        warn "whiptail nicht gefunden - installiere..."
        apt update -y && apt install -y whiptail
    fi
}

# ============================================================================
# MODUS-AUSWAHL
# ============================================================================

# Zeigt das Modus-Auswahlmenü
# Gibt den gewählten Modus zurück: beginner, admin oder leer bei Abbruch
show_mode_menu() {
    local choice

    choice=$(whiptail --title "MCI Coaching OS - Modus wählen" \
        --menu "\nWähle deinen Erfahrungsmodus:\n" 18 70 3 \
        "beginner" "🎓 Anfängermodus - Ausführliche Erklärungen für Schüler" \
        "admin"    "⚡ Admin-Modus - Minimale Ausgabe, schnell" \
        "auto"     "🤖 Auto-Modus - Vollautomatisch ohne Interaktion" \
        3>&1 1>&2 2>&3)

    if [ $? -eq 0 ]; then
        echo "$choice"
    else
        echo ""
    fi
}

# Liefert den Anzeigenamen für einen Modus
get_mode_display_name() {
    local mode="${1:-${MCI_MODE}}"

    case "$mode" in
        beginner)
            echo "🎓 Anfängermodus"
            ;;
        admin)
            echo "⚡ Admin-Modus"
            ;;
        auto)
            echo "🤖 Auto-Modus"
            ;;
        *)
            echo "❓ Unbekannt"
            ;;
    esac
}

# ============================================================================
# HAUPTMENÜ
# ============================================================================

# Zeigt das Hauptmenü beim Start
# Gibt die gewählte Aktion zurück: install, mode, guide, progress, settings, exit
show_main_menu() {
    local current_mode_display
    current_mode_display=$(get_mode_display_name)

    local choice
    choice=$(whiptail --title "MCI Coaching OS - Hauptmenü" \
        --menu "\n  Willkommen bei MCI Coaching OS!\n  Aktueller Modus: ${current_mode_display}\n\n  Wähle eine Option:\n" 22 75 6 \
        "install"  "🚀 Installation starten" \
        "mode"     "📚 Modus wählen (Anfänger/Admin)" \
        "guide"    "📖 Anleitung anzeigen" \
        "progress" "🏆 Fortschritt & Achievements" \
        "settings" "⚙️  Einstellungen" \
        "exit"     "❌ Beenden" \
        3>&1 1>&2 2>&3)

    if [ $? -eq 0 ]; then
        echo "$choice"
    else
        echo "exit"
    fi
}

# ============================================================================
# EINSTELLUNGEN
# ============================================================================

# Zeigt das Einstellungsmenü
show_settings_menu() {
    local disk_info hostname_info mode_info user_info password_info

    # Aktuelle Einstellungen sammeln
    disk_info="${DISK:-nicht gesetzt}"
    hostname_info="${HOSTNAME:-mci-workstation}"
    mode_info=$(get_mode_display_name)
    user_info="${USERNAME:-schueler}"
    if is_master_password_set; then
        password_info="✓ gesetzt"
    else
        password_info="✗ nicht gesetzt"
    fi

    local choice
    choice=$(whiptail --title "MCI Coaching OS - Einstellungen" \
        --menu "\nAktuelle Konfiguration:\n\n  Festplatte:    ${disk_info}\n  Hostname:      ${hostname_info}\n  Benutzername:  ${user_info}\n  Master-PW:     ${password_info}\n  Modus:         ${mode_info}\n\nWähle eine Einstellung:\n" 26 75 7 \
        "disk"     "💾 Zielfestplatte ändern" \
        "hostname" "🏷️  Computername ändern" \
        "user"     "👤 Benutzername ändern" \
        "password" "🔐 Master-Passwort ändern" \
        "mode"     "📚 Modus wechseln" \
        "reset"    "🔄 Auf Standardwerte zurücksetzen" \
        "back"     "⬅️  Zurück zum Hauptmenü" \
        3>&1 1>&2 2>&3)

    if [ $? -eq 0 ]; then
        echo "$choice"
    else
        echo "back"
    fi
}

# Zeigt Festplatten-Auswahl
show_disk_selection() {
    local disks=()
    local disk_info

    # Verfügbare Festplatten sammeln (nur echte Disks, keine Partitionen)
    while IFS= read -r line; do
        local name size
        name=$(echo "$line" | awk '{print $1}')
        size=$(echo "$line" | awk '{print $2}')
        # Nur ganze Disks (sda, nvme0n1, etc.) - keine Partitionen
        if [[ "$name" =~ ^(sd[a-z]|nvme[0-9]+n[0-9]+|vd[a-z])$ ]]; then
            disks+=("/dev/$name" "$size")
        fi
    done < <(lsblk -d -n -o NAME,SIZE 2>/dev/null)

    if [ ${#disks[@]} -eq 0 ]; then
        whiptail --title "Fehler" --msgbox "Keine Festplatten gefunden!" 8 50
        return 1
    fi

    local choice
    choice=$(whiptail --title "Zielfestplatte wählen" \
        --menu "\n⚠️  ACHTUNG: Alle Daten auf der gewählten Festplatte werden gelöscht!\n\nVerfügbare Festplatten:\n" 18 70 "${#disks[@]}" \
        "${disks[@]}" \
        3>&1 1>&2 2>&3)

    if [ $? -eq 0 ]; then
        echo "$choice"
    else
        echo ""
    fi
}

# Zeigt Hostname-Eingabe
show_hostname_input() {
    local current_hostname="${HOSTNAME:-mci-workstation}"

    local new_hostname
    new_hostname=$(whiptail --title "Computername eingeben" \
        --inputbox "\nGib einen Namen für diesen Computer ein.\n\nFÜR SCHÜLER:\nDer Hostname ist der Name deines Computers im Netzwerk.\nVerwende nur Buchstaben, Zahlen und Bindestriche.\n\nBeispiele: mci-pc01, schueler-laptop, informatik-raum\n" 18 70 \
        "$current_hostname" \
        3>&1 1>&2 2>&3)

    if [ $? -eq 0 ]; then
        echo "$new_hostname"
    else
        echo ""
    fi
}

# ============================================================================
# ANLEITUNG
# ============================================================================

# Zeigt die Installations-Anleitung
show_guide() {
    whiptail --title "MCI Coaching OS - Anleitung" \
        --scrolltext \
        --msgbox "
═══════════════════════════════════════════════════════════════════
                    INSTALLATIONS-ANLEITUNG
═══════════════════════════════════════════════════════════════════

1. VORBEREITUNG
   ─────────────
   • Sichere alle wichtigen Daten auf einem USB-Stick
   • Schließe das Gerät an eine Stromquelle an
   • Stelle sicher, dass du eine Internetverbindung hast

2. INSTALLATION STARTEN
   ─────────────────────
   • Wähle im Hauptmenü 'Installation starten'
   • Wähle die Zielfestplatte (ALLE DATEN WERDEN GELÖSCHT!)
   • Vergib ein sicheres Passwort

3. WÄHREND DER INSTALLATION
   ────────────────────────
   • Im Anfängermodus erklärt dir das System jeden Schritt
   • Bei Fragen: Lies die Erklärungen in den blauen Boxen
   • Die Installation dauert ca. 30-60 Minuten

4. NACH DER INSTALLATION
   ─────────────────────
   • Der Computer startet automatisch neu
   • Melde dich mit deinem Benutzernamen an
   • Entdecke die Lerneinheiten im Startmenü!

═══════════════════════════════════════════════════════════════════
TASTATUR-TIPPS FÜR DIESES MENÜ:
   • Pfeiltasten ↑↓  = Navigation
   • Tab-Taste       = Zwischen Bereichen wechseln
   • Enter           = Auswahl bestätigen
   • Esc             = Abbrechen
═══════════════════════════════════════════════════════════════════
" 30 75
}

# ============================================================================
# MASTER-PASSWORT
# ============================================================================
# FÜR SCHÜLER: Ein Master-Passwort wird für alles verwendet:
# - Festplattenverschlüsselung (LUKS) - schützt deine Daten
# - Root-Passwort - für Systemverwaltung (sudo)
# - Benutzer-Passwort - für die Anmeldung am Desktop
#
# Das macht es einfacher, sich nur EIN sicheres Passwort zu merken!
# ============================================================================

# Zeigt die Master-Passwort-Eingabe
# Setzt MASTER_PASSWORD, LUKS_PASSWORD, ROOT_PASSWORD, USER_PASSWORD
show_master_password_input() {
    local password1 password2
    local min_length=12

    while true; do
        # Erstes Passwort abfragen
        password1=$(whiptail --title "Master-Passwort festlegen" \
            --passwordbox "
╔═══════════════════════════════════════════════════════════════════╗
║                    🔐 MASTER-PASSWORT                             ║
╠═══════════════════════════════════════════════════════════════════╣
║                                                                    ║
║  Dieses Passwort wird verwendet für:                              ║
║                                                                    ║
║    • Festplattenverschlüsselung (LUKS)                            ║
║    • Administrator-Zugang (Root/sudo)                              ║
║    • Benutzer-Anmeldung am Desktop                                 ║
║                                                                    ║
║  ─────────────────────────────────────────────────────────────    ║
║  ANFORDERUNGEN:                                                    ║
║    • Mindestens ${min_length} Zeichen                                        ║
║    • Verwende Groß-/Kleinbuchstaben, Zahlen, Sonderzeichen        ║
║                                                                    ║
╚═══════════════════════════════════════════════════════════════════╝

Gib dein Master-Passwort ein:" 24 75 \
            3>&1 1>&2 2>&3)

        # Abbruch?
        if [ $? -ne 0 ]; then
            return 1
        fi

        # Mindestlänge prüfen
        if [ ${#password1} -lt $min_length ]; then
            whiptail --title "Passwort zu kurz" \
                --msgbox "\n❌ Das Passwort muss mindestens ${min_length} Zeichen haben!\n\nDein Passwort hat nur ${#password1} Zeichen.\n" 12 60
            continue
        fi

        # Passwort wiederholen
        password2=$(whiptail --title "Master-Passwort bestätigen" \
            --passwordbox "\nGib das Passwort zur Bestätigung erneut ein:\n" 10 60 \
            3>&1 1>&2 2>&3)

        # Abbruch?
        if [ $? -ne 0 ]; then
            return 1
        fi

        # Passwörter vergleichen
        if [ "$password1" != "$password2" ]; then
            whiptail --title "Passwörter stimmen nicht überein" \
                --msgbox "\n❌ Die Passwörter stimmen nicht überein!\n\nBitte versuche es erneut.\n" 10 60
            continue
        fi

        # Passwort-Stärke prüfen und anzeigen
        local strength=0
        local tips=""

        [[ "$password1" =~ [a-z] ]] && ((strength++))
        [[ "$password1" =~ [A-Z] ]] && ((strength++))
        [[ "$password1" =~ [0-9] ]] && ((strength++))
        [[ "$password1" =~ [^a-zA-Z0-9] ]] && ((strength++))
        [ ${#password1} -ge 16 ] && ((strength++))

        case $strength in
            0|1) tips="⚠️ Schwaches Passwort - Füge Großbuchstaben, Zahlen oder Sonderzeichen hinzu" ;;
            2|3) tips="✓ Mittleres Passwort - Gut, aber könnte stärker sein" ;;
            4|5) tips="✓ Starkes Passwort - Sehr gut!" ;;
        esac

        # Bestätigung mit Stärke-Anzeige
        if whiptail --title "Passwort bestätigen" \
            --yesno "\nPasswort-Stärke: ${tips}\n\nMöchtest du dieses Passwort verwenden?\n" 12 70; then

            # Alle Passwort-Variablen setzen
            MASTER_PASSWORD="$password1"
            LUKS_PASSWORD="$password1"
            ROOT_PASSWORD="$password1"
            USER_PASSWORD="$password1"
            export MASTER_PASSWORD LUKS_PASSWORD ROOT_PASSWORD USER_PASSWORD

            return 0
        fi
        # Sonst: Schleife fortsetzen für neues Passwort
    done
}

# Prüft ob Master-Passwort gesetzt ist
is_master_password_set() {
    [ -n "${MASTER_PASSWORD:-}" ]
}

# ============================================================================
# BENUTZER-KONFIGURATION
# ============================================================================

# Zeigt Benutzername-Eingabe
show_username_input() {
    local default_user="${USERNAME:-schueler}"

    local new_username
    new_username=$(whiptail --title "Benutzername festlegen" \
        --inputbox "
Gib einen Benutzernamen für dein Konto ein.

FÜR SCHÜLER:
Der Benutzername ist dein Anmeldename am Computer.
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

REGELN:
  • Nur Kleinbuchstaben (a-z)
  • Zahlen erlaubt (0-9)
  • Unterstrich erlaubt (_)
  • Keine Leerzeichen!

Beispiele: max, anna2024, info_schueler
" 22 65 "$default_user" \
        3>&1 1>&2 2>&3)

    if [ $? -eq 0 ]; then
        # Validierung
        if [[ "$new_username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
            echo "$new_username"
        else
            whiptail --title "Ungültiger Benutzername" \
                --msgbox "\n❌ Der Benutzername ist ungültig!\n\nNur Kleinbuchstaben, Zahlen und Unterstrich erlaubt.\nMuss mit Buchstabe oder Unterstrich beginnen.\n" 12 60
            echo ""
        fi
    else
        echo ""
    fi
}

# Zeigt vollständigen Namen-Eingabe
show_fullname_input() {
    local default_name="${USER_FULL_NAME:-MCI Schüler}"

    local new_name
    new_name=$(whiptail --title "Vollständiger Name" \
        --inputbox "\nGib deinen vollständigen Namen ein.\n\nDieser wird im System angezeigt, z.B. im Anmeldebildschirm.\n\nBeispiel: Max Mustermann\n" 14 60 "$default_name" \
        3>&1 1>&2 2>&3)

    if [ $? -eq 0 ]; then
        echo "$new_name"
    else
        echo ""
    fi
}

# ============================================================================
# INSTALLATIONS-ASSISTENT
# ============================================================================

# Führt den vollständigen Installations-Assistenten durch
# Sammelt alle notwendigen Informationen
run_installation_wizard() {
    local result

    # Schritt 1: Festplatte auswählen
    notify "Schritt 1/4: Zielfestplatte auswählen"
    if [ -z "${DISK:-}" ]; then
        result=$(show_disk_selection)
        if [ -z "$result" ]; then
            return 1
        fi
        DISK="$result"
        export DISK
    fi

    # Schritt 2: Benutzername
    notify "Schritt 2/4: Benutzerkonto einrichten"
    if [ -z "${USERNAME:-}" ]; then
        result=$(show_username_input)
        if [ -z "$result" ]; then
            return 1
        fi
        USERNAME="$result"
        export USERNAME
    fi

    # Vollständiger Name
    if [ -z "${USER_FULL_NAME:-}" ]; then
        result=$(show_fullname_input)
        if [ -n "$result" ]; then
            USER_FULL_NAME="$result"
            export USER_FULL_NAME
        fi
    fi

    # Schritt 3: Hostname
    notify "Schritt 3/4: Computername festlegen"
    if [ -z "${HOSTNAME:-}" ] || [ "${HOSTNAME}" = "mci-workstation" ]; then
        result=$(show_hostname_input)
        if [ -n "$result" ]; then
            HOSTNAME="$result"
            export HOSTNAME
        else
            HOSTNAME="mci-workstation"
            export HOSTNAME
        fi
    fi

    # Schritt 4: Master-Passwort
    notify "Schritt 4/4: Master-Passwort festlegen"
    if ! is_master_password_set; then
        if ! show_master_password_input; then
            return 1
        fi
    fi

    # Zusammenfassung anzeigen
    show_installation_summary

    return $?
}

# Zeigt Installations-Zusammenfassung
show_installation_summary() {
    local disk_size
    disk_size=$(lsblk -d -n -o SIZE "${DISK}" 2>/dev/null || echo "?")

    whiptail --title "Installations-Zusammenfassung" \
        --yesno "
╔═══════════════════════════════════════════════════════════════════╗
║                    📋 ZUSAMMENFASSUNG                             ║
╠═══════════════════════════════════════════════════════════════════╣
║                                                                    ║
║  Zielfestplatte:     ${DISK} (${disk_size})
║  Computername:       ${HOSTNAME:-mci-workstation}
║  Benutzername:       ${USERNAME:-schueler}
║  Vollständiger Name: ${USER_FULL_NAME:-MCI Schüler}
║                                                                    ║
║  ─────────────────────────────────────────────────────────────    ║
║                                                                    ║
║  Das Master-Passwort wird verwendet für:                          ║
║    ✓ Festplattenverschlüsselung (LUKS)                            ║
║    ✓ Root-Passwort (sudo)                                          ║
║    ✓ Benutzer-Passwort (Anmeldung)                                 ║
║                                                                    ║
╠═══════════════════════════════════════════════════════════════════╣
║                                                                    ║
║  ⚠️  WARNUNG: Alle Daten auf ${DISK} werden GELÖSCHT!
║                                                                    ║
╚═══════════════════════════════════════════════════════════════════╝

Installation jetzt starten?" 28 75

    return $?
}

# ============================================================================
# BESTÄTIGUNGS-DIALOGE
# ============================================================================

# Bestätigungsdialog vor der Installation
confirm_installation() {
    local disk="${1:-${DISK}}"
    local disk_size

    # Festplattengröße ermitteln
    disk_size=$(lsblk -d -n -o SIZE "$disk" 2>/dev/null || echo "unbekannt")

    whiptail --title "Installation bestätigen" \
        --yesno "
╔═══════════════════════════════════════════════════════════════════╗
║                    ⚠️  LETZTE WARNUNG  ⚠️                          ║
╠═══════════════════════════════════════════════════════════════════╣
║                                                                    ║
║  Zielfestplatte:  ${disk}                                         ║
║  Größe:           ${disk_size}                                    ║
║                                                                    ║
║  ═══════════════════════════════════════════════════════════════  ║
║                                                                    ║
║     ALLE DATEN AUF DIESER FESTPLATTE WERDEN UNWIDERRUFLICH        ║
║                        GELÖSCHT!                                   ║
║                                                                    ║
║  ═══════════════════════════════════════════════════════════════  ║
║                                                                    ║
║  Bist du SICHER, dass du fortfahren möchtest?                     ║
║                                                                    ║
╚═══════════════════════════════════════════════════════════════════╝
" 22 75

    return $?
}

# Abbruch-Bestätigung
confirm_exit() {
    whiptail --title "Beenden bestätigen" \
        --yesno "\nMöchtest du MCI Coaching OS wirklich beenden?\n" 10 50

    return $?
}

# ============================================================================
# WILLKOMMENS-NACHRICHT
# ============================================================================

# Zeigt die Willkommensnachricht beim ersten Start
show_welcome() {
    whiptail --title "Willkommen bei MCI Coaching OS!" \
        --msgbox "
╔═══════════════════════════════════════════════════════════════════╗
║                                                                    ║
║              🎓  MCI COACHING OS  🎓                              ║
║                                                                    ║
║         Deutsche Bildungs-Distribution für Schulen                 ║
║                                                                    ║
╠═══════════════════════════════════════════════════════════════════╣
║                                                                    ║
║  MCI Coaching OS ist ein Linux-Betriebssystem, das speziell       ║
║  für den Einsatz in Schulen entwickelt wurde.                     ║
║                                                                    ║
║  Was dich erwartet:                                                ║
║  ─────────────────                                                 ║
║  • Moderner KDE Plasma 6 Desktop                                   ║
║  • Python, Datenbanken und Web-Entwicklung                         ║
║  • Interaktive Lerneinheiten                                       ║
║  • Sicher und DSGVO-konform                                        ║
║                                                                    ║
║  Bereit? Dann wähle im nächsten Menü deinen Modus!                ║
║                                                                    ║
╚═══════════════════════════════════════════════════════════════════╝
" 24 75
}

# ============================================================================
# MENÜ-HAUPTSCHLEIFE
# ============================================================================

# Führt die Menü-Hauptschleife aus
# Gibt die finale Aktion zurück: "install" oder "exit"
run_menu_loop() {
    local action result

    # Whiptail prüfen
    check_whiptail

    # Willkommen anzeigen (nur beim ersten Start)
    if [ ! -f /tmp/.mci_menu_shown ]; then
        show_welcome
        touch /tmp/.mci_menu_shown
    fi

    while true; do
        action=$(show_main_menu)

        case "$action" in
            install)
                # Installations-Assistent ausführen
                if run_installation_wizard; then
                    echo "install"
                    return 0
                fi
                ;;

            mode)
                result=$(show_mode_menu)
                if [ -n "$result" ]; then
                    MCI_MODE="$result"
                    export MCI_MODE
                    success "Modus gewechselt zu: $(get_mode_display_name)"
                fi
                ;;

            guide)
                show_guide
                ;;

            progress)
                # Progress-Bibliothek laden falls vorhanden
                if [ -f "${MENU_LIB_DIR}/progress.sh" ]; then
                    source "${MENU_LIB_DIR}/progress.sh"
                    show_achievements_menu
                else
                    whiptail --title "Fortschritt" \
                        --msgbox "\nDas Achievement-System wird beim ersten\nInstallationslauf aktiviert.\n" 10 50
                fi
                ;;

            settings)
                while true; do
                    local setting
                    setting=$(show_settings_menu)

                    case "$setting" in
                        disk)
                            result=$(show_disk_selection)
                            if [ -n "$result" ]; then
                                DISK="$result"
                                export DISK
                            fi
                            ;;
                        hostname)
                            result=$(show_hostname_input)
                            if [ -n "$result" ]; then
                                HOSTNAME="$result"
                                export HOSTNAME
                            fi
                            ;;
                        user)
                            result=$(show_username_input)
                            if [ -n "$result" ]; then
                                USERNAME="$result"
                                export USERNAME
                            fi
                            # Auch vollständigen Namen abfragen
                            result=$(show_fullname_input)
                            if [ -n "$result" ]; then
                                USER_FULL_NAME="$result"
                                export USER_FULL_NAME
                            fi
                            ;;
                        password)
                            show_master_password_input
                            ;;
                        mode)
                            result=$(show_mode_menu)
                            if [ -n "$result" ]; then
                                MCI_MODE="$result"
                                export MCI_MODE
                            fi
                            ;;
                        reset)
                            DISK=""
                            HOSTNAME="mci-workstation"
                            USERNAME="schueler"
                            USER_FULL_NAME="MCI Schüler"
                            MCI_MODE="beginner"
                            MASTER_PASSWORD=""
                            LUKS_PASSWORD=""
                            ROOT_PASSWORD=""
                            USER_PASSWORD=""
                            export DISK HOSTNAME USERNAME USER_FULL_NAME MCI_MODE
                            export MASTER_PASSWORD LUKS_PASSWORD ROOT_PASSWORD USER_PASSWORD
                            whiptail --title "Zurückgesetzt" \
                                --msgbox "\nAlle Einstellungen wurden zurückgesetzt.\n" 8 50
                            ;;
                        back|*)
                            break
                            ;;
                    esac
                done
                ;;

            exit|*)
                if confirm_exit; then
                    echo "exit"
                    return 1
                fi
                ;;
        esac
    done
}

# ============================================================================
# SCHNELL-INSTALLATION (ohne Menü)
# ============================================================================

# Startet die Installation direkt ohne Menü
# Für Admin-Modus oder wenn alles konfiguriert ist
quick_install_prompt() {
    whiptail --title "Schnelle Installation" \
        --yesno "\nAlle Einstellungen sind konfiguriert.\n\nMöchtest du die Installation jetzt starten?\n\n  Festplatte: ${DISK}\n  Hostname:   ${HOSTNAME:-mci-workstation}\n  Modus:      $(get_mode_display_name)\n" 16 60

    return $?
}
