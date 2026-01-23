#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Bootloader (systemd-boot + UKI)
# ============================================================================
# Dieses Modul konfiguriert den Bootloader für Secure Boot.
# Es erstellt signierte Unified Kernel Images (UKI) für sicheres Booten.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist ein Bootloader?
# ============================================================================
# Der Bootloader ist das erste Programm, das nach dem Einschalten läuft.
# Er lädt das Betriebssystem (Linux) in den Speicher.
#
# Boot-Prozess eines Computers:
# ┌─────────────────────────────────────────────────────────────┐
# │  1. BIOS/UEFI    →  Hardware-Initialisierung               │
# │  2. Bootloader   →  Lädt den Kernel (Linux)                │
# │  3. Kernel       →  Startet das Betriebssystem             │
# │  4. systemd      →  Startet alle Dienste                   │
# │  5. Login        →  Du kannst dich anmelden!               │
# └─────────────────────────────────────────────────────────────┘
#
# Secure Boot:
# - Prüft, ob der Kernel "signiert" (digital unterschrieben) ist
# - Verhindert, dass Malware beim Booten geladen wird
# - MOK (Machine Owner Key) = Dein eigener Signatur-Schlüssel
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - ENABLE_MOK_SIGNED_UKI: true/false für Secure Boot
# - MOK_ENROLL_PASSWORD: Passwort für MOK-Registrierung
# - kernel_params: Kernel-Kommandozeilen-Parameter

# ============================================================================
# KERNEL-KONFIGURATION
# ============================================================================
# Konfiguriert wie der Kernel installiert und gestartet wird.
# UKI = Unified Kernel Image (Kernel + initramfs in einer Datei)
# ============================================================================

configure_kernel_install() {
    if [ "${ENABLE_MOK_SIGNED_UKI}" != "true" ]; then
        echo "Secure Boot nicht aktiviert - überspringe UKI-Konfiguration"
        return 0
    fi

    notify "Konfiguriere Kernel-Installation für Secure Boot..."

    # Kernel-Install Konfiguration
    cat <<'EOF' > ${target}/etc/kernel/install.conf
# ============================================================================
# MCI Coaching OS - Kernel-Installations-Konfiguration
# ============================================================================
# UKI = Unified Kernel Image (Kernel + initramfs + Kommandozeile)
# ============================================================================

layout=uki
uki_generator=ukify
initrd_generator=dracut
EOF

    # UKI-Konfiguration
    cat <<'EOF' > ${target}/etc/kernel/uki.conf
# ============================================================================
# MCI Coaching OS - UKI-Konfiguration
# ============================================================================
# Diese Datei konfiguriert die Erstellung von Unified Kernel Images.
# UKIs werden mit dem MOK-Schlüssel signiert für Secure Boot.
# ============================================================================

[UKI]
Cmdline=@/etc/kernel/cmdline
SecureBootCertificate=/etc/kernel/mok.cert.pem
SecureBootPrivateKey=/etc/kernel/mok.priv.pem
EOF

    # Kernel-Kommandozeile speichern
    echo "${kernel_params}" > ${target}/etc/kernel/cmdline

    success "Kernel-Installation konfiguriert"
}

# ============================================================================
# MOK-SCHLÜSSEL GENERIEREN
# ============================================================================
# MOK = Machine Owner Key - Ein Schlüsselpaar zur Signierung des Kernels.
# Der öffentliche Schlüssel wird im UEFI registriert.
# Der private Schlüssel signiert den Kernel.
# ============================================================================

generate_mok_keys() {
    if [ "${ENABLE_MOK_SIGNED_UKI}" != "true" ]; then
        return 0
    fi

    notify "Generiere MOK-Schlüssel für Secure Boot..."

    # Passwort-Hash für mokutil erstellen
    mokutil "--generate-hash=${MOK_ENROLL_PASSWORD}" > ${target}/tmp/mok.key

    cat <<'EOF' > ${target}/tmp/run_mok.sh
#!/bin/bash
set -e

# ============================================================================
# MOK-Schlüssel generieren und konfigurieren
# ============================================================================

# Zertifikat und Schlüssel im PEM-Format erstellen
ukify genkey --config /etc/kernel/uki.conf

# In DER-Format konvertieren (für UEFI)
openssl x509 -in /etc/kernel/mok.cert.pem -out /etc/kernel/mok.cert.der -outform der
openssl rsa -in /etc/kernel/mok.priv.pem -out /etc/kernel/mok.priv.der -outform der

# Symlinks für DKMS (Dynamic Kernel Module Support)
# DKMS signiert Kernel-Module (z.B. NVIDIA-Treiber) automatisch
mkdir -p /var/lib/dkms
ln -sf /etc/kernel/mok.priv.pem /var/lib/dkms/mok.key
ln -sf /etc/kernel/mok.cert.der /var/lib/dkms/mok.pub

# Symlinks im Ubuntu-kompatiblen Verzeichnis
mkdir -p /var/lib/shim-signed/mok
ln -sf /etc/kernel/mok.cert.der /var/lib/shim-signed/mok/MOK-Kernel.der
ln -sf /etc/kernel/mok.cert.pem /var/lib/shim-signed/mok/MOK-Kernel.pem
ln -sf /etc/kernel/mok.priv.der /var/lib/shim-signed/mok/MOK-Kernel.priv

# MOK in UEFI-Datenbank registrieren (erfordert Neustart + Bestätigung)
mokutil --import /etc/kernel/mok.cert.der --hash-file /tmp/mok.key
EOF

    chroot ${target}/ bash /tmp/run_mok.sh

    # Passwort-Hash löschen (Sicherheit!)
    rm -f ${target}/tmp/mok.key ${target}/tmp/run_mok.sh

    success "MOK-Schlüssel generiert und registriert"
    warn "Nach dem Neustart: MOK im UEFI bestätigen (Passwort: ${MOK_ENROLL_PASSWORD})"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_bootloader_info() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   BOOTLOADER-ÜBERSICHT                         ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Bootloader:       systemd-boot"
    echo "Kernel-Format:    UKI (Unified Kernel Image)"
    echo "Secure Boot:      ${ENABLE_MOK_SIGNED_UKI}"
    echo ""
    if [ "${ENABLE_MOK_SIGNED_UKI}" == "true" ]; then
        echo "MOK-Zertifikat:   /etc/kernel/mok.cert.pem"
        echo "MOK-Schlüssel:    /etc/kernel/mok.priv.pem"
        echo ""
        echo "WICHTIG: Beim ersten Start erscheint der MOK-Manager."
        echo "         Wähle 'Enroll MOK' und gib das MOK-Passwort ein."
    fi
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

setup_bootloader() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 7: BOOTLOADER EINRICHTEN                    ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    configure_kernel_install
    generate_mok_keys
    show_bootloader_info

    log "Bootloader-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    setup_bootloader
fi
