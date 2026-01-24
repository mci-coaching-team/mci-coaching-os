#!/bin/bash
# ============================================================================
# MCI COACHING OS - Smoke Tests
# ============================================================================
# Schnelle Basis-Tests zur Validierung der Installation.
# Diese Tests pruefen, ob alle wichtigen Komponenten vorhanden sind.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# VERWENDUNG
# ============================================================================
#   ./smoke-tests.sh              # Alle Tests ausfuehren
#   ./smoke-tests.sh --quick      # Nur schnelle Tests
#   ./smoke-tests.sh --verbose    # Ausfuehrliche Ausgabe
# ============================================================================

set -euo pipefail

# ============================================================================
# KONFIGURATION
# ============================================================================

VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

# Farben
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Zaehler
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_SKIPPED=0

# Optionen
VERBOSE=0
QUICK_MODE=0

# ============================================================================
# HILFSFUNKTIONEN
# ============================================================================

log() {
    echo -e "${BLUE}[INFO]${NC} $*"
}

pass() {
    echo -e "${GREEN}[PASS]${NC} $*"
    ((TESTS_PASSED++)) || true
}

fail() {
    echo -e "${RED}[FAIL]${NC} $*"
    ((TESTS_FAILED++)) || true
}

skip() {
    echo -e "${YELLOW}[SKIP]${NC} $*"
    ((TESTS_SKIPPED++)) || true
}

section() {
    echo ""
    echo "============================================================================"
    echo " $*"
    echo "============================================================================"
}

# ============================================================================
# DATEI-TESTS
# ============================================================================

test_installer_modules() {
    section "Installer-Module"

    local modules=(
        "00_config.sh"
        "01_partition.sh"
        "02_encryption.sh"
        "03_filesystem.sh"
        "04_bootstrap.sh"
        "05_sources.sh"
        "06_packages.sh"
        "07_bootloader.sh"
        "08_users.sh"
        "09_desktop.sh"
        "10_education.sh"
        "11_security.sh"
        "12_cleanup.sh"
        "13_ai.sh"
        "14_branding.sh"
        "15_performance.sh"
        "16_tools.sh"
        "17_systemd_services.sh"
    )

    for module in "${modules[@]}"; do
        local path="${PROJECT_ROOT}/scripts/installer/modules/${module}"
        if [ -f "$path" ]; then
            pass "Modul existiert: $module"
        else
            fail "Modul fehlt: $module"
        fi
    done
}

test_mci_tools() {
    section "MCI-Tools"

    local tools=(
        "mci-about"
        "mci-update"
        "mci-cleanup"
        "mci-health-check"
        "mci-zram-setup"
        "mci-security-audit"
        "mci-health-monitor"
        "mci-firstboot"
        "mci-backup"
        "mci-wallpaper-switch"
    )

    for tool in "${tools[@]}"; do
        local path="${PROJECT_ROOT}/installer-files/usr/local/bin/${tool}"
        if [ -f "$path" ]; then
            if [ -x "$path" ]; then
                pass "Tool vorhanden und ausfuehrbar: $tool"
            else
                fail "Tool nicht ausfuehrbar: $tool"
            fi
        else
            fail "Tool fehlt: $tool"
        fi
    done
}

test_systemd_services() {
    section "Systemd-Services"

    local system_services=(
        "mci-zram.service"
        "mci-security-audit.service"
        "mci-security-audit.timer"
        "mci-health-monitor.service"
        "mci-firstboot.service"
    )

    local user_services=(
        "mci-backup.service"
        "mci-backup.timer"
        "mci-wallpaper-day.service"
        "mci-wallpaper-day.timer"
        "mci-wallpaper-night.service"
        "mci-wallpaper-night.timer"
    )

    log "System-Services:"
    for service in "${system_services[@]}"; do
        local path="${PROJECT_ROOT}/installer-files/etc/systemd/system/${service}"
        if [ -f "$path" ]; then
            pass "System-Service: $service"
        else
            fail "System-Service fehlt: $service"
        fi
    done

    log "User-Services:"
    for service in "${user_services[@]}"; do
        local path="${PROJECT_ROOT}/installer-files/etc/systemd/user/${service}"
        if [ -f "$path" ]; then
            pass "User-Service: $service"
        else
            fail "User-Service fehlt: $service"
        fi
    done
}

test_apparmor_profiles() {
    section "AppArmor-Profile"

    local profiles=(
        "mci-firefox"
        "mci-chromium"
        "mci-libreoffice"
        "mci-vlc"
        "mci-thunderbird"
        "mci-ollama"
        "mci-open-webui"
    )

    for profile in "${profiles[@]}"; do
        local path="${PROJECT_ROOT}/installer-files/etc/apparmor.d/${profile}"
        if [ -f "$path" ]; then
            pass "AppArmor-Profil: $profile"
        else
            fail "AppArmor-Profil fehlt: $profile"
        fi
    done
}

test_modprobe_blacklists() {
    section "Modprobe-Blacklists"

    local blacklists=(
        "mci-fs-blacklist.conf"
        "mci-network-blacklist.conf"
        "mci-misc-blacklist.conf"
    )

    for blacklist in "${blacklists[@]}"; do
        local path="${PROJECT_ROOT}/installer-files/etc/modprobe.d/${blacklist}"
        if [ -f "$path" ]; then
            pass "Modprobe-Blacklist: $blacklist"
        else
            fail "Modprobe-Blacklist fehlt: $blacklist"
        fi
    done
}

test_desktop_entries() {
    section "Desktop-Eintraege"

    local entries=(
        "mci-about.desktop"
        "mci-update.desktop"
        "mci-cleanup.desktop"
        "mci-health-check.desktop"
        "mci-backup.desktop"
        "mci-security-audit.desktop"
        "mci-wallpaper-switch.desktop"
    )

    for entry in "${entries[@]}"; do
        local path="${PROJECT_ROOT}/installer-files/usr/share/applications/${entry}"
        if [ -f "$path" ]; then
            pass "Desktop-Eintrag: $entry"
        else
            fail "Desktop-Eintrag fehlt: $entry"
        fi
    done
}

test_config_files() {
    section "Konfigurationsdateien"

    local configs=(
        "installer-files/boot/efi/installer.ini"
        "installer-files/etc/default/zram-config"
        "installer-files/etc/sysctl.d/99-mci-performance.conf"
        "installer-files/etc/sysctl.d/99-mci-security.conf"
        "installer-files/etc/mci-coaching-os/firstboot-flatpaks.txt"
    )

    for config in "${configs[@]}"; do
        local path="${PROJECT_ROOT}/${config}"
        if [ -f "$path" ]; then
            pass "Konfiguration: $(basename "$config")"
        else
            fail "Konfiguration fehlt: $config"
        fi
    done
}

# ============================================================================
# SYNTAX-TESTS
# ============================================================================

test_shellcheck() {
    section "ShellCheck-Validierung"

    if ! command -v shellcheck &> /dev/null; then
        skip "ShellCheck nicht installiert"
        return
    fi

    local scripts=(
        "scripts/installer/installer.sh"
        "scripts/installer/modules/00_config.sh"
        "scripts/installer/modules/15_performance.sh"
        "scripts/installer/modules/16_tools.sh"
        "scripts/installer/modules/17_systemd_services.sh"
        "installer-files/usr/local/bin/mci-about"
        "installer-files/usr/local/bin/mci-update"
        "installer-files/usr/local/bin/mci-cleanup"
        "installer-files/usr/local/bin/mci-health-check"
    )

    local errors=0
    for script in "${scripts[@]}"; do
        local path="${PROJECT_ROOT}/${script}"
        if [ -f "$path" ]; then
            if shellcheck -S error "$path" &>/dev/null; then
                [ "$VERBOSE" -eq 1 ] && pass "ShellCheck OK: $(basename "$script")"
            else
                fail "ShellCheck Fehler: $(basename "$script")"
                ((errors++)) || true
            fi
        fi
    done

    if [ "$errors" -eq 0 ]; then
        pass "Alle Skripte bestehen ShellCheck (Error-Level)"
    fi
}

test_bash_syntax() {
    section "Bash-Syntax-Validierung"

    local scripts
    scripts=$(find "${PROJECT_ROOT}/scripts" -name "*.sh" -type f 2>/dev/null)

    local errors=0
    while IFS= read -r script; do
        if [ -f "$script" ]; then
            if bash -n "$script" 2>/dev/null; then
                [ "$VERBOSE" -eq 1 ] && pass "Syntax OK: $(basename "$script")"
            else
                fail "Syntax-Fehler: $(basename "$script")"
                ((errors++)) || true
            fi
        fi
    done <<< "$scripts"

    if [ "$errors" -eq 0 ]; then
        pass "Alle Shell-Skripte haben gueltige Syntax"
    fi
}

# ============================================================================
# BUILD-TESTS
# ============================================================================

test_go_build() {
    section "Go-Backend Build"

    if ! command -v go &> /dev/null; then
        skip "Go nicht installiert"
        return
    fi

    local backend_dir="${PROJECT_ROOT}/backend"
    if [ ! -d "$backend_dir" ]; then
        skip "Backend-Verzeichnis nicht gefunden"
        return
    fi

    cd "$backend_dir"
    if go build -v ./... &>/dev/null; then
        pass "Go-Backend kompiliert erfolgreich"
    else
        fail "Go-Backend Build fehlgeschlagen"
    fi
    cd - >/dev/null
}

test_frontend_deps() {
    section "Frontend-Abhaengigkeiten"

    local frontend_dir="${PROJECT_ROOT}/frontend"
    if [ ! -d "$frontend_dir" ]; then
        skip "Frontend-Verzeichnis nicht gefunden"
        return
    fi

    if [ -f "${frontend_dir}/package.json" ]; then
        pass "package.json vorhanden"
    else
        fail "package.json fehlt"
    fi

    if [ -f "${frontend_dir}/vite.config.js" ] || [ -f "${frontend_dir}/vite.config.ts" ]; then
        pass "Vite-Konfiguration vorhanden"
    else
        fail "Vite-Konfiguration fehlt"
    fi
}

# ============================================================================
# ZUSAMMENFASSUNG
# ============================================================================

show_summary() {
    local total=$((TESTS_PASSED + TESTS_FAILED + TESTS_SKIPPED))

    echo ""
    echo "============================================================================"
    echo "                         TEST-ZUSAMMENFASSUNG"
    echo "============================================================================"
    echo ""
    echo -e "Gesamt:    ${total} Tests"
    echo -e "${GREEN}Bestanden: ${TESTS_PASSED}${NC}"
    echo -e "${RED}Fehler:    ${TESTS_FAILED}${NC}"
    echo -e "${YELLOW}Übersprungen: ${TESTS_SKIPPED}${NC}"
    echo ""

    if [ "$TESTS_FAILED" -eq 0 ]; then
        echo -e "${GREEN}Alle Tests bestanden!${NC}"
        return 0
    else
        echo -e "${RED}${TESTS_FAILED} Test(s) fehlgeschlagen!${NC}"
        return 1
    fi
}

# ============================================================================
# HAUPTPROGRAMM
# ============================================================================

show_help() {
    cat << EOF
MCI Coaching OS - Smoke Tests v${VERSION}

Verwendung: $(basename "$0") [OPTIONEN]

Optionen:
  -h, --help      Diese Hilfe anzeigen
  -v, --verbose   Ausfuehrliche Ausgabe
  -q, --quick     Nur schnelle Tests (keine Build-Tests)

Beispiele:
  $(basename "$0")              # Alle Tests
  $(basename "$0") --quick      # Nur Datei-Tests
  $(basename "$0") --verbose    # Mit Details
EOF
}

main() {
    # Argumente parsen
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -v|--verbose)
                VERBOSE=1
                shift
                ;;
            -q|--quick)
                QUICK_MODE=1
                shift
                ;;
            *)
                echo "Unbekannte Option: $1"
                show_help
                exit 1
                ;;
        esac
    done

    echo ""
    echo "MCI Coaching OS - Smoke Tests v${VERSION}"
    echo "Projekt: ${PROJECT_ROOT}"
    echo ""

    # Datei-Tests (immer)
    test_installer_modules
    test_mci_tools
    test_systemd_services
    test_apparmor_profiles
    test_modprobe_blacklists
    test_desktop_entries
    test_config_files

    # Syntax-Tests
    test_bash_syntax

    if [ "$QUICK_MODE" -eq 0 ]; then
        # ShellCheck (optional)
        test_shellcheck

        # Build-Tests
        test_go_build
        test_frontend_deps
    fi

    # Zusammenfassung
    show_summary
}

main "$@"
