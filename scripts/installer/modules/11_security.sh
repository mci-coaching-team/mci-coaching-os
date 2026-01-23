#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Sicherheit (DSGVO-konform)
# ============================================================================
# Dieses Modul implementiert grundlegende Sicherheitsmaßnahmen:
# - Firewall (UFW)
# - Automatische Sicherheitsupdates
# - Grundlegende Systemhärtung
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Warum ist IT-Sicherheit wichtig?
# ============================================================================
# Computer sind ständig Angriffen ausgesetzt:
#
# ┌─────────────────────────────────────────────────────────────┐
# │                    BEDROHUNGEN                              │
# ├─────────────────────────────────────────────────────────────┤
# │  Malware        │  Schadsoftware, Viren, Trojaner          │
# │  Ransomware     │  Verschlüsselt Daten, fordert Lösegeld   │
# │  Phishing       │  Täuschung um Passwörter zu stehlen      │
# │  Hacker         │  Unbefugter Zugriff auf Systeme          │
# │  Datenlecks     │  Private Informationen werden öffentlich │
# └─────────────────────────────────────────────────────────────┘
#
# Schutzmaßnahmen in diesem Modul:
#
# 1. FIREWALL (UFW)
#    Kontrolliert welche Netzwerkverbindungen erlaubt sind.
#    Standardeinstellung: Alles Eingehende blockiert.
#
# 2. AUTOMATISCHE UPDATES
#    Sicherheitslücken werden automatisch gepatcht.
#    Du musst nicht selbst daran denken!
#
# 3. FESTPLATTENVERSCHLÜSSELUNG (bereits in 02_encryption.sh)
#    Daten sind ohne Passwort nicht lesbar.
#
# DSGVO-RELEVANZ:
# Die Datenschutz-Grundverordnung (DSGVO) verlangt "angemessene
# technische Maßnahmen" zum Schutz personenbezogener Daten.
# Verschlüsselung und Firewall erfüllen diese Anforderung!
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System

# ============================================================================
# FIREWALL INSTALLIEREN UND KONFIGURIEREN
# ============================================================================
# UFW = Uncomplicated Firewall (unkomplizierte Firewall)
# Sie ist einfach zu bedienen und sehr effektiv.
# ============================================================================

install_firewall() {
    notify "Installiere und konfiguriere Firewall (UFW)..."

    cat <<'EOF' > ${target}/tmp/run_firewall.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# ============================================================================
# FIREWALL INSTALLATION
# ============================================================================

apt install -y ufw

# ============================================================================
# STANDARD-REGELN SETZEN
# ============================================================================
# deny incoming: Alle eingehenden Verbindungen blockieren
# allow outgoing: Alle ausgehenden Verbindungen erlauben
#
# Das bedeutet:
# - Niemand kann sich unaufgefordert verbinden (sicher!)
# - Du kannst normal im Internet surfen (bequem!)
# ============================================================================

ufw default deny incoming
ufw default allow outgoing

# ============================================================================
# FIREWALL AKTIVIEREN
# ============================================================================
# 'echo y' beantwortet die Bestätigungsfrage automatisch

echo "y" | ufw enable

# Status anzeigen (für Log)
ufw status verbose

EOF

    chroot ${target}/ bash /tmp/run_firewall.sh
    rm -f ${target}/tmp/run_firewall.sh

    success "Firewall installiert und aktiviert"
}

# ============================================================================
# AUTOMATISCHE SICHERHEITSUPDATES
# ============================================================================
# unattended-upgrades installiert kritische Updates automatisch.
# So bleibt das System sicher, auch wenn niemand aktiv Updates macht.
# ============================================================================

configure_auto_updates() {
    notify "Konfiguriere automatische Sicherheitsupdates..."

    cat <<'EOF' > ${target}/tmp/run_updates.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# ============================================================================
# AUTOMATISCHE UPDATES INSTALLATION
# ============================================================================

apt install -y unattended-upgrades apt-listchanges

# ============================================================================
# APT PERIODISCHE UPDATES KONFIGURIEREN
# ============================================================================
# Update-Package-Lists "1": Täglich Paketlisten aktualisieren
# Unattended-Upgrade "1": Täglich Updates installieren
# AutocleanInterval "7": Wöchentlich alte Pakete aufräumen
# ============================================================================

cat > /etc/apt/apt.conf.d/20auto-upgrades <<CONF
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
CONF

# ============================================================================
# UNATTENDED-UPGRADES KONFIGURATION
# ============================================================================
# Nur Sicherheitsupdates werden automatisch installiert.
# Kein automatischer Neustart (könnte Arbeit unterbrechen).
# ============================================================================

cat > /etc/apt/apt.conf.d/50unattended-upgrades <<CONF
Unattended-Upgrade::Allowed-Origins {
    "\${distro_id}:\${distro_codename}";
    "\${distro_id}:\${distro_codename}-security";
    "\${distro_id}:\${distro_codename}-updates";
};
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
CONF

EOF

    chroot ${target}/ bash /tmp/run_updates.sh
    rm -f ${target}/tmp/run_updates.sh

    success "Automatische Sicherheitsupdates konfiguriert"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_security_info() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   SICHERHEITS-ÜBERSICHT                        ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Aktivierte Sicherheitsmaßnahmen:"
    echo ""
    echo "  [✓] Festplattenverschlüsselung (LUKS)"
    echo "      → Daten ohne Passwort nicht lesbar"
    echo ""
    echo "  [✓] Firewall (UFW)"
    echo "      → Eingehende Verbindungen blockiert"
    echo "      → Ausgehende Verbindungen erlaubt"
    echo ""
    echo "  [✓] Automatische Sicherheitsupdates"
    echo "      → Tägliche Prüfung auf Updates"
    echo "      → Kritische Patches automatisch installiert"
    echo ""
    echo "DSGVO-Konformität:"
    echo "  Diese Maßnahmen entsprechen den Anforderungen der"
    echo "  Datenschutz-Grundverordnung (Art. 32 DSGVO)."
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_security() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 11: SICHERHEIT KONFIGURIEREN                ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    install_firewall
    configure_auto_updates
    show_security_info

    log "Security-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_security
fi
