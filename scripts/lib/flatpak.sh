#!/bin/bash
# shellcheck disable=SC2034  # Variablen werden von anderen Modulen verwendet

# ============================================================================
# MCI COACHING OS - Flatpak Hilfsfunktionen
# ============================================================================
# Dieses Modul enthält Funktionen zur Installation von Flatpak-Anwendungen.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Flatpak?
# ============================================================================
# Flatpak ist ein modernes Paketformat für Linux-Anwendungen:
#
# ┌─────────────────────────────────────────────────────────────┐
# │  Vorteile von Flatpak                                       │
# ├─────────────────────────────────────────────────────────────┤
# │  • Sandbox: Apps laufen isoliert (mehr Sicherheit)         │
# │  • Aktuell: Immer neueste Versionen verfügbar              │
# │  • Universal: Funktioniert auf allen Linux-Distributionen  │
# │  • Einfach: Updates über Discover App-Store                │
# └─────────────────────────────────────────────────────────────┘
#
# Flathub ist der größte App-Store für Flatpak:
#   https://flathub.org
# ============================================================================

# ============================================================================
# FLATPAK-ANWENDUNGEN DEFINITIONEN
# ============================================================================
# Format: "flatpak_id|name|kategorie|beschreibung"

# Office & Produktivität
FLATPAK_LIBREOFFICE="org.libreoffice.LibreOffice|LibreOffice|office|Komplettes Office-Paket"

# Grafik & Design
FLATPAK_GIMP="org.gimp.GIMP|GIMP|grafik|Professionelle Bildbearbeitung"
FLATPAK_INKSCAPE="org.inkscape.Inkscape|Inkscape|grafik|Vektorgrafik-Editor"

# Entwicklung
FLATPAK_GEANY="org.geany.Geany|Geany|entwicklung|Leichtgewichtiger Code-Editor"

# Datenbanken
FLATPAK_SQLITEBROWSER="io.github.sqlitebrowser.sqlitebrowser|DB Browser for SQLite|datenbank|SQLite Datenbank-Manager"

# Bildung & Wissenschaft
FLATPAK_KALZIUM="org.kde.kalzium|Kalzium|bildung|Interaktives Periodensystem"

# Browser
FLATPAK_FIREFOX="org.mozilla.firefox|Firefox|browser|Sicherer Webbrowser"

# KDE-Anwendungen (optional, da viele in task-kde-desktop enthalten)
FLATPAK_OKULAR="org.kde.okular|Okular|kde|PDF- und Dokumenten-Viewer"
FLATPAK_GWENVIEW="org.kde.gwenview|Gwenview|kde|Bildbetrachter"
FLATPAK_KATE="org.kde.kate|Kate|kde|Erweiterer Text-Editor"
FLATPAK_ARK="org.kde.ark|Ark|kde|Archiv-Manager"
FLATPAK_KCALC="org.kde.kcalc|KCalc|kde|Taschenrechner"

# KI / Künstliche Intelligenz
FLATPAK_ALPACA="com.jeffser.Alpaca|Alpaca|ki|KI-Chat-Oberfläche für Ollama"
FLATPAK_ALPACA_OLLAMA="com.jeffser.Alpaca.Plugins.Ollama|Ollama Plugin|ki|Lokale KI-Engine"
FLATPAK_ALPACA_AMD="com.jeffser.Alpaca.Plugins.AMD|AMD ROCm Plugin|ki|GPU-Beschleunigung für AMD"

# ============================================================================
# HILFSFUNKTIONEN
# ============================================================================

# Extrahiert Flatpak-ID aus Definition
get_flatpak_id() {
    echo "$1" | cut -d'|' -f1
}

# Extrahiert Namen aus Definition
get_flatpak_name() {
    echo "$1" | cut -d'|' -f2
}

# Extrahiert Kategorie aus Definition
get_flatpak_category() {
    echo "$1" | cut -d'|' -f3
}

# Extrahiert Beschreibung aus Definition
get_flatpak_description() {
    echo "$1" | cut -d'|' -f4
}

# ============================================================================
# FLATPAK INSTALLATION
# ============================================================================

# Installiert eine einzelne Flatpak-Anwendung
# Parameter: $1 = Flatpak-Definition (z.B. $FLATPAK_LIBREOFFICE)
#            $2 = target (Mount-Punkt, optional für chroot)
install_flatpak_app() {
    local definition="$1"
    local target="${2:-}"

    local flatpak_id
    local name
    local description

    flatpak_id=$(get_flatpak_id "$definition")
    name=$(get_flatpak_name "$definition")
    description=$(get_flatpak_description "$definition")

    if [ -z "$flatpak_id" ]; then
        warn "Ungültige Flatpak-Definition"
        return 1
    fi

    notify "Installiere Flatpak: ${name} (${flatpak_id})..."

    if [ -n "$target" ]; then
        # Installation im chroot-Umgebung
        chroot "${target}/" flatpak install -y --noninteractive flathub "$flatpak_id" || {
            warn "Flatpak ${name} konnte nicht installiert werden"
            return 1
        }
    else
        # Direkte Installation
        flatpak install -y --noninteractive flathub "$flatpak_id" || {
            warn "Flatpak ${name} konnte nicht installiert werden"
            return 1
        }
    fi

    success "Flatpak ${name} installiert"
    return 0
}

# Installiert mehrere Flatpak-Anwendungen
# Parameter: $1 = target (Mount-Punkt)
#            $2+ = Liste von Flatpak-Definitionen
install_flatpak_apps() {
    local target="$1"
    shift

    local installed=0
    local failed=0

    for definition in "$@"; do
        if install_flatpak_app "$definition" "$target"; then
            ((installed++))
        else
            ((failed++))
        fi
    done

    echo ""
    echo "Flatpak-Installation abgeschlossen:"
    echo "  Erfolgreich: ${installed}"
    echo "  Fehlgeschlagen: ${failed}"
    echo ""

    return $failed
}

# ============================================================================
# FLATPAK-SKRIPT FÜR CHROOT ERSTELLEN
# ============================================================================
# Da Flatpak im chroot besondere Behandlung braucht, erstellen wir ein
# Skript das nach dem ersten Boot ausgeführt wird.

# Erstellt ein First-Boot-Skript für Flatpak-Installation
# Parameter: $1 = target (Mount-Punkt)
#            $2+ = Liste von Flatpak-IDs
create_flatpak_firstboot_script() {
    local target="$1"
    shift
    local flatpak_ids=("$@")

    notify "Erstelle Flatpak First-Boot-Skript..."

    # Systemd-Service für First-Boot
    cat <<'EOF' > "${target}/etc/systemd/system/mci-flatpak-setup.service"
[Unit]
Description=MCI Coaching OS - Flatpak-Anwendungen installieren
After=network-online.target
Wants=network-online.target
ConditionPathExists=!/var/lib/mci-flatpak-done

[Service]
Type=oneshot
ExecStart=/usr/local/bin/mci-flatpak-setup.sh
ExecStartPost=/usr/bin/touch /var/lib/mci-flatpak-done
RemainAfterExit=yes
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

    # Installations-Skript erstellen
    cat > "${target}/usr/local/bin/mci-flatpak-setup.sh" <<SCRIPT
#!/bin/bash
# MCI Coaching OS - Automatische Flatpak-Installation
# Wird beim ersten Boot ausgeführt

set -e

echo "========================================"
echo "MCI Coaching OS - Flatpak Setup"
echo "========================================"

# Warten auf Netzwerk
sleep 5

# Flathub hinzufügen falls nicht vorhanden
if ! flatpak remote-list | grep -q flathub; then
    echo "Füge Flathub Repository hinzu..."
    flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
fi

# Flatpak-Anwendungen installieren
FLATPAKS=(
SCRIPT

    # Flatpak-IDs zum Skript hinzufügen
    for id in "${flatpak_ids[@]}"; do
        echo "    \"$id\"" >> "${target}/usr/local/bin/mci-flatpak-setup.sh"
    done

    cat >> "${target}/usr/local/bin/mci-flatpak-setup.sh" <<'SCRIPT'
)

for app in "${FLATPAKS[@]}"; do
    echo "Installiere: $app"
    flatpak install -y --noninteractive flathub "$app" || echo "Warnung: $app konnte nicht installiert werden"
done

echo "========================================"
echo "Flatpak-Setup abgeschlossen!"
echo "========================================"
SCRIPT

    chmod +x "${target}/usr/local/bin/mci-flatpak-setup.sh"

    # Service aktivieren
    chroot "${target}/" systemctl enable mci-flatpak-setup.service 2>/dev/null || true

    success "Flatpak First-Boot-Skript erstellt"
}

# ============================================================================
# BILDUNGS-FLATPAKS (Convenience-Funktion)
# ============================================================================

# Installiert alle Bildungs-Flatpaks
# Parameter: $1 = target (Mount-Punkt)
install_education_flatpaks() {
    local target="$1"

    notify "Bereite Flatpak-Installation für Bildungssoftware vor..."

    # Liste der Flatpak-IDs für Bildungssoftware
    local flatpak_ids=(
        "org.libreoffice.LibreOffice"
        "org.gimp.GIMP"
        "org.inkscape.Inkscape"
        "org.geany.Geany"
        "io.github.sqlitebrowser.sqlitebrowser"
        "org.kde.kalzium"
    )

    create_flatpak_firstboot_script "$target" "${flatpak_ids[@]}"
}

# ============================================================================
# BROWSER UND KDE-APPS (Convenience-Funktion)
# ============================================================================

# Installiert Browser und optionale KDE-Apps als Flatpaks
# Parameter: $1 = target (Mount-Punkt)
#            $2 = "full" für alle KDE-Apps, sonst nur Browser
install_browser_flatpaks() {
    local target="$1"
    local mode="${2:-minimal}"

    notify "Bereite Flatpak-Installation für Browser vor..."

    local flatpak_ids=(
        "org.mozilla.firefox"
    )

    # Optionale KDE-Apps im Full-Modus
    if [ "$mode" == "full" ]; then
        flatpak_ids+=(
            "org.kde.okular"
            "org.kde.gwenview"
            "org.kde.kate"
            "org.kde.ark"
        )
    fi

    create_flatpak_firstboot_script "$target" "${flatpak_ids[@]}"
}

# ============================================================================
# KOMBINIERTE INSTALLATION
# ============================================================================

# Installiert alle empfohlenen Flatpaks (Bildung + Browser)
# Parameter: $1 = target (Mount-Punkt)
install_all_recommended_flatpaks() {
    local target="$1"

    notify "Bereite Flatpak-Installation für alle empfohlenen Apps vor..."

    # Alle empfohlenen Flatpak-IDs
    local flatpak_ids=(
        # Browser
        "org.mozilla.firefox"

        # Office
        "org.libreoffice.LibreOffice"

        # Grafik
        "org.gimp.GIMP"
        "org.inkscape.Inkscape"

        # Entwicklung
        "org.geany.Geany"

        # Datenbanken
        "io.github.sqlitebrowser.sqlitebrowser"

        # Bildung
        "org.kde.kalzium"

        # KDE-Apps (optional, da teilweise in task-kde-desktop)
        "org.kde.okular"
    )

    create_flatpak_firstboot_script "$target" "${flatpak_ids[@]}"

    success "Flatpak First-Boot für ${#flatpak_ids[@]} Anwendungen konfiguriert"
}

# ============================================================================
# KI-FLATPAKS (Convenience-Funktion)
# ============================================================================

# Installiert KI-Werkzeuge (Alpaca + Ollama)
# Parameter: $1 = target (Mount-Punkt)
#            $2 = "amd" für AMD GPU-Unterstützung (optional)
install_ai_flatpaks() {
    local target="$1"
    local gpu_support="${2:-}"

    notify "Bereite Flatpak-Installation für KI-Werkzeuge vor..."

    # Liste der KI-Flatpak-IDs
    local flatpak_ids=(
        "com.jeffser.Alpaca"                    # Alpaca GUI
        "com.jeffser.Alpaca.Plugins.Ollama"     # Ollama Engine
    )

    # AMD GPU-Unterstützung hinzufügen
    if [ "$gpu_support" == "amd" ]; then
        flatpak_ids+=("com.jeffser.Alpaca.Plugins.AMD")
    fi

    create_flatpak_firstboot_script "$target" "${flatpak_ids[@]}"

    success "KI-Flatpaks für First-Boot konfiguriert"
}

# ============================================================================
# INFO-FUNKTIONEN
# ============================================================================

# Zeigt Übersicht der zu installierenden Flatpaks
show_flatpak_info() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║              FLATPAK-ANWENDUNGEN (First-Boot)                  ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Folgende Anwendungen werden beim ersten Start installiert:"
    echo ""
    echo "  Browser:"
    echo "    • Firefox (org.mozilla.firefox)"
    echo ""
    echo "  Office & Produktivität:"
    echo "    • LibreOffice (org.libreoffice.LibreOffice)"
    echo ""
    echo "  Grafik & Design:"
    echo "    • GIMP - Bildbearbeitung (org.gimp.GIMP)"
    echo "    • Inkscape - Vektorgrafik (org.inkscape.Inkscape)"
    echo ""
    echo "  Entwicklung & Datenbanken:"
    echo "    • Geany - Code-Editor (org.geany.Geany)"
    echo "    • DB Browser for SQLite (io.github.sqlitebrowser.sqlitebrowser)"
    echo ""
    echo "  Bildung:"
    echo "    • Kalzium - Periodensystem (org.kde.kalzium)"
    echo ""
    echo "  Hinweis: Installation erfolgt automatisch beim ersten Boot"
    echo "           (benötigt Internetverbindung)"
    echo ""
}
