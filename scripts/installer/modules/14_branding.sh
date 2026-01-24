#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Branding und Theme-Konfiguration
# ============================================================================
# Dieses Modul installiert das MCI Coaching OS Branding:
# - Plymouth Boot-Theme mit LUKS-Passwort-Dialog
# - WhiteSur KDE Plasma Theme (macOS-ähnlich)
# - Kvantum für Qt-Anwendungen
# - SDDM Login-Screen Theme
# - KWin Desktop-Effekte
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Branding?
# ============================================================================
# Branding bedeutet, dass ein System ein einheitliches Aussehen bekommt.
# Dazu gehören:
#
# ┌─────────────────────────────────────────────────────────────┐
# │  Element            │  Beschreibung                         │
# ├─────────────────────┼───────────────────────────────────────┤
# │  Plymouth           │  Animation beim Hochfahren            │
# │  SDDM               │  Login-Bildschirm (Anmeldung)         │
# │  KDE Theme          │  Farben, Fenster, Icons               │
# │  Kvantum            │  Stil für Qt-Anwendungen              │
# │  KWin-Effekte       │  Animationen (Wackeln, Transparenz)   │
# └─────────────────────┴───────────────────────────────────────┘
#
# Das WhiteSur-Theme ist von Apple's macOS inspiriert und bietet:
# - Modernes, elegantes Aussehen
# - Dunkler Modus für augenschonendes Arbeiten
# - Konsistentes Design über alle Anwendungen
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - ENABLE_BRANDING: true/false

# ============================================================================
# PLYMOUTH BOOT-THEME
# ============================================================================
# Plymouth zeigt eine Animation während des Bootens an.
# Das MCI-Theme enthält auch einen Passwort-Dialog für LUKS.

install_plymouth_theme() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Installiere MCI Coaching OS Plymouth-Theme..."

    # Plymouth-Theme-Verzeichnis erstellen
    mkdir -p "${target}/usr/share/plymouth/themes/mci-coaching"

    # Theme-Dateien kopieren (aus dem Installer-Image)
    if [ -d "/usr/share/plymouth/themes/mci-coaching" ]; then
        cp -r /usr/share/plymouth/themes/mci-coaching/* \
            "${target}/usr/share/plymouth/themes/mci-coaching/"
    elif [ -d "/usr/share/mci-coaching-os/branding/plymouth" ]; then
        cp -r /usr/share/mci-coaching-os/branding/plymouth/* \
            "${target}/usr/share/plymouth/themes/mci-coaching/"
    else
        warn "Plymouth-Theme nicht gefunden auf Installationsmedium"
        return 0
    fi

    # Plymouth-Konfiguration setzen
    mkdir -p "${target}/etc/plymouth"
    cat > "${target}/etc/plymouth/plymouthd.conf" <<'EOF'
# MCI Coaching OS Plymouth Configuration
[Daemon]
Theme=mci-coaching
ShowDelay=0
EOF

    # Theme als Standard setzen
    chroot "${target}/" plymouth-set-default-theme mci-coaching 2>/dev/null || true

    # Initramfs neu generieren (für Plymouth)
    if [ -f "${target}/usr/bin/dracut" ]; then
        chroot "${target}/" dracut --force --regenerate-all 2>/dev/null || true
    fi

    success "Plymouth-Theme installiert"
}

# ============================================================================
# WHITESUR KDE THEME
# ============================================================================
# WhiteSur ist ein macOS-inspiriertes Theme für KDE Plasma.
# GitHub: https://github.com/vinceliuice/WhiteSur-kde

install_whitesur_theme() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Installiere WhiteSur KDE Theme..."

    # WhiteSur-Theme herunterladen und installieren
    cat > "${target}/tmp/install_whitesur.sh" <<'SCRIPT'
#!/bin/bash
set -e

# Temporäres Verzeichnis
TEMP_DIR=$(mktemp -d)
cd "$TEMP_DIR"

# WhiteSur-kde herunterladen
echo "Lade WhiteSur-kde herunter..."
git clone --depth=1 https://github.com/vinceliuice/WhiteSur-kde.git

# Installieren (system-weit)
cd WhiteSur-kde
./install.sh

# SDDM-Theme installieren
if [ -d "sddm" ]; then
    ./sddm/install.sh
fi

# Aufräumen
cd /
rm -rf "$TEMP_DIR"

echo "WhiteSur-kde installiert"
SCRIPT

    chmod +x "${target}/tmp/install_whitesur.sh"
    chroot "${target}/" bash /tmp/install_whitesur.sh 2>/dev/null || {
        warn "WhiteSur-Theme konnte nicht heruntergeladen werden (kein Netzwerk?)"
        warn "Theme wird beim ersten Boot nachinstalliert"
        create_whitesur_firstboot_script
    }
    rm -f "${target}/tmp/install_whitesur.sh"

    success "WhiteSur-Theme installiert"
}

# Fallback: First-Boot Installation
create_whitesur_firstboot_script() {
    cat <<'EOF' > "${target}/etc/systemd/system/mci-whitesur-install.service"
[Unit]
Description=MCI Coaching OS - WhiteSur Theme installieren
After=network-online.target
Wants=network-online.target
ConditionPathExists=!/var/lib/mci-whitesur-done

[Service]
Type=oneshot
ExecStart=/usr/local/bin/mci-whitesur-install.sh
ExecStartPost=/usr/bin/touch /var/lib/mci-whitesur-done
RemainAfterExit=yes
TimeoutStartSec=600

[Install]
WantedBy=multi-user.target
EOF

    cat > "${target}/usr/local/bin/mci-whitesur-install.sh" <<'SCRIPT'
#!/bin/bash
set -e

TEMP_DIR=$(mktemp -d)
cd "$TEMP_DIR"

# WhiteSur-kde
git clone --depth=1 https://github.com/vinceliuice/WhiteSur-kde.git
cd WhiteSur-kde
./install.sh
[ -d "sddm" ] && ./sddm/install.sh

# WhiteSur Icons (optional)
cd "$TEMP_DIR"
git clone --depth=1 https://github.com/vinceliuice/WhiteSur-icon-theme.git
cd WhiteSur-icon-theme
./install.sh

rm -rf "$TEMP_DIR"
SCRIPT

    chmod +x "${target}/usr/local/bin/mci-whitesur-install.sh"
    chroot "${target}/" systemctl enable mci-whitesur-install.service 2>/dev/null || true
}

# ============================================================================
# KVANTUM THEME ENGINE
# ============================================================================
# Kvantum sorgt für einheitliches Aussehen von Qt-Anwendungen

install_kvantum() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Installiere Kvantum Theme-Engine..."

    # Kvantum installieren
    chroot "${target}/" apt install -y qt6-style-kvantum qt6-style-kvantum-themes 2>/dev/null || \
    chroot "${target}/" apt install -y kvantum qt5-style-kvantum 2>/dev/null || true

    # Kvantum-Konfiguration für alle Benutzer (Skeleton)
    mkdir -p "${target}/etc/skel/.config/Kvantum"
    cat > "${target}/etc/skel/.config/Kvantum/kvantum.kvconfig" <<'EOF'
[General]
theme=WhiteSur
EOF

    # Widget-Style auf Kvantum setzen
    mkdir -p "${target}/etc/skel/.config"
    # Wird in configure_kde_defaults gesetzt

    success "Kvantum installiert"
}

# ============================================================================
# KDE STANDARD-KONFIGURATION
# ============================================================================
# Setzt die Standard-Einstellungen für neue Benutzer

configure_kde_defaults() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere KDE Plasma Standardeinstellungen..."

    # kdeglobals - Globale KDE-Einstellungen
    cat > "${target}/etc/skel/.config/kdeglobals" <<'EOF'
[ColorEffects:Disabled]
ChangeSelectionColor=
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
Enable=
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=112,111,110
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

[Colors:Button]
BackgroundAlternate=77,77,77
BackgroundNormal=101,101,101
DecorationFocus=49,91,239
DecorationHover=49,91,239
ForegroundActive=61,174,233
ForegroundInactive=189,195,199
ForegroundLink=41,128,185
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundNormal=252,252,252
ForegroundPositive=39,174,96
ForegroundVisited=127,140,141

[Colors:Selection]
BackgroundAlternate=79,127,239
BackgroundNormal=49,91,239
DecorationFocus=255,255,255
DecorationHover=255,255,255
ForegroundActive=252,252,252
ForegroundInactive=130,156,239
ForegroundLink=253,188,75
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundNormal=255,255,255
ForegroundPositive=39,174,96
ForegroundVisited=128,152,239

[Colors:View]
BackgroundAlternate=48,48,48
BackgroundNormal=36,36,36
DecorationFocus=49,91,239
DecorationHover=49,91,239
ForegroundActive=49,91,239
ForegroundInactive=160,160,160
ForegroundLink=49,91,239
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundNormal=252,252,252
ForegroundPositive=39,174,96
ForegroundVisited=120,120,120

[Colors:Window]
BackgroundAlternate=66,66,66
BackgroundNormal=54,54,54
DecorationFocus=49,91,239
DecorationHover=49,91,239
ForegroundActive=49,91,239
ForegroundInactive=160,160,160
ForegroundLink=49,91,239
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundNormal=252,252,252
ForegroundPositive=39,174,96
ForegroundVisited=120,120,120

[General]
widgetStyle=kvantum-dark

[KDE]
LookAndFeelPackage=com.github.vinceliuice.WhiteSur-dark

[WM]
activeBackground=51,51,51
activeBlend=171,171,171
activeForeground=252,252,252
inactiveBackground=66,66,66
inactiveBlend=85,85,85
inactiveForeground=170,170,170
EOF

    success "KDE Standardeinstellungen konfiguriert"
}

# ============================================================================
# KWIN DESKTOP-EFFEKTE
# ============================================================================
# Konfiguriert die Desktop-Effekte wie Wobbly Windows, Transparenz, etc.

configure_kwin_effects() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere KWin Desktop-Effekte..."

    # KWin-Konfiguration
    cat > "${target}/etc/skel/.config/kwinrc" <<'EOF'
[Desktops]
Number=1
Rows=1

[NightColor]
Active=true
NightTemperature=4500

[Plugins]
# Visuelle Effekte
diminactiveEnabled=true
fallapartEnabled=true
sheetEnabled=true
slidebackEnabled=true
translucencyEnabled=true
wobblywindowsEnabled=true

# Maus-Effekte
hidecursorEnabled=true
mouseclickEnabled=true
trackmouseEnabled=true

# Fenster-Thumbnails
thumbnailasideEnabled=true

[Tiling]
padding=4

[Wayland]
VirtualKeyboardEnabled=true

[Xwayland]
Scale=1

[Effect-wobblywindows]
Drag=85
MoveFactor=15
Stiffness=10
WobsType=Move

[Effect-translucency]
Dialogs=100
DropdownMenus=100
Menus=100
MoveResize=90
PopupMenus=100
EOF

    success "KWin-Effekte konfiguriert"
}

# ============================================================================
# SDDM LOGIN-THEME
# ============================================================================
# Konfiguriert den Login-Bildschirm

configure_sddm_theme() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere SDDM Login-Theme..."

    # SDDM-Konfiguration
    mkdir -p "${target}/etc/sddm.conf.d"
    cat > "${target}/etc/sddm.conf.d/10-mci-theme.conf" <<'EOF'
[Theme]
Current=WhiteSur-dark

[General]
# Automatische Anmeldung deaktiviert (Sicherheit)
Autologin=false
EOF

    success "SDDM-Theme konfiguriert"
}

# ============================================================================
# PANEL-KONFIGURATION (Floating Panels)
# ============================================================================

configure_plasma_panels() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere Plasma-Panels..."

    # Plasma Shell Konfiguration (Floating Panels)
    cat > "${target}/etc/skel/.config/plasmashellrc" <<'EOF'
[PlasmaViews][Panel 2]
floating=1

[PlasmaViews][Panel 2][Defaults]
thickness=44
EOF

    success "Plasma-Panels konfiguriert"
}

# ============================================================================
# DOLPHIN DATEIMANAGER
# ============================================================================

configure_dolphin() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere Dolphin Dateimanager..."

    cat > "${target}/etc/skel/.config/dolphinrc" <<'EOF'
[General]
Version=202

[MainWindow]
MenuBar=Disabled
ToolBarsMovable=Disabled
EOF

    success "Dolphin konfiguriert"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_branding_info() {
    if [ "${ENABLE_BRANDING}" != "true" ]; then
        return 0
    fi

    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   BRANDING-ÜBERSICHT                           ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Installierte Komponenten:"
    echo "  • Plymouth Boot-Theme (MCI Coaching)"
    echo "  • WhiteSur KDE Plasma Theme (Dark Mode)"
    echo "  • Kvantum Theme-Engine"
    echo "  • SDDM Login-Screen (WhiteSur-dark)"
    echo ""
    echo "KWin Desktop-Effekte:"
    echo "  • Wobbly Windows (wackelnde Fenster)"
    echo "  • Translucency (Transparenz)"
    echo "  • Dim Inactive (inaktive Fenster abdunkeln)"
    echo "  • Night Color (Nachtmodus)"
    echo ""
    echo "Das Design kann über Systemeinstellungen → Erscheinungsbild"
    echo "angepasst werden."
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_branding() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 14: BRANDING INSTALLIEREN                   ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    install_plymouth_theme
    install_kvantum
    install_whitesur_theme
    configure_kde_defaults
    configure_kwin_effects
    configure_sddm_theme
    configure_plasma_panels
    configure_dolphin
    show_branding_info

    log "Branding-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_branding
fi
