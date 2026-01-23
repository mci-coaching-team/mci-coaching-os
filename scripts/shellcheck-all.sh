#!/bin/bash
# =============================================================================
# MCI COACHING OS - ShellCheck Validierung
# =============================================================================
# Dieses Skript prüft alle Shell-Skripte auf Fehler und Best Practices.
#
# Version: 0.9 BETA
# Datum: 23.01.2026
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# =============================================================================
# FÜR SCHÜLER: Was ist ShellCheck?
# =============================================================================
# ShellCheck ist ein statischer Analyse-Tool für Shell-Skripte. Es findet:
#   - Syntaxfehler
#   - Sicherheitsprobleme (z.B. fehlende Anführungszeichen)
#   - Portabilitätsprobleme
#   - Stilprobleme
#
# Verwendung:
#   ./shellcheck-all.sh           # Alle Skripte prüfen
#   ./shellcheck-all.sh --fix     # Mit Vorschlägen
#   ./shellcheck-all.sh --ci      # Für CI/CD (exit code)
# =============================================================================

set -e

# Farben
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Skript-Verzeichnis
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Optionen
CI_MODE=false
FIX_MODE=false
VERBOSE=false

# Parameter verarbeiten
while [[ $# -gt 0 ]]; do
    case $1 in
        --ci)
            CI_MODE=true
            shift
            ;;
        --fix)
            FIX_MODE=true
            shift
            ;;
        --verbose|-v)
            VERBOSE=true
            shift
            ;;
        --help|-h)
            echo "Verwendung: $0 [--ci] [--fix] [--verbose]"
            echo ""
            echo "Optionen:"
            echo "  --ci      CI/CD-Modus (Exit-Code bei Fehlern)"
            echo "  --fix     Zeige Korrekturvorschläge"
            echo "  --verbose Ausführliche Ausgabe"
            exit 0
            ;;
        *)
            echo "Unbekannte Option: $1"
            exit 1
            ;;
    esac
done

# Prüfen ob ShellCheck installiert ist
if ! command -v shellcheck &> /dev/null; then
    echo -e "${RED}Fehler: ShellCheck ist nicht installiert!${NC}"
    echo ""
    echo "Installation:"
    echo "  Debian/Ubuntu: sudo apt install shellcheck"
    echo "  Arch Linux:    sudo pacman -S shellcheck"
    echo "  macOS:         brew install shellcheck"
    echo ""
    echo "Oder als Container:"
    echo "  podman run --rm -v \"\$PWD:/mnt\" koalaman/shellcheck:stable /mnt/script.sh"
    exit 1
fi

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}MCI Coaching OS - ShellCheck Validierung${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "ShellCheck Version: $(shellcheck --version | head -2 | tail -1)"
echo ""

# Alle Shell-Skripte finden
mapfile -t SCRIPTS < <(find "$PROJECT_DIR/scripts" -name "*.sh" -type f | sort)

echo -e "Gefunden: ${#SCRIPTS[@]} Shell-Skripte"
echo ""

# Zähler
TOTAL=0
PASSED=0
WARNINGS=0
ERRORS=0

# ShellCheck-Optionen
SHELLCHECK_OPTS=(
    --shell=bash
    --severity=warning
    --external-sources
)

if [ "$FIX_MODE" = true ]; then
    SHELLCHECK_OPTS+=(--format=diff)
else
    SHELLCHECK_OPTS+=(--format=tty)
fi

# Jedes Skript prüfen
for script in "${SCRIPTS[@]}"; do
    TOTAL=$((TOTAL + 1))
    relative_path="${script#$PROJECT_DIR/}"

    if [ "$VERBOSE" = true ]; then
        echo -e "${BLUE}Prüfe:${NC} $relative_path"
    fi

    # ShellCheck ausführen
    if output=$(shellcheck "${SHELLCHECK_OPTS[@]}" "$script" 2>&1); then
        PASSED=$((PASSED + 1))
        if [ "$VERBOSE" = true ]; then
            echo -e "  ${GREEN}✓ OK${NC}"
        fi
    else
        # Unterscheiden zwischen Warnungen und Fehlern
        if echo "$output" | grep -q "error"; then
            ERRORS=$((ERRORS + 1))
            echo -e "${RED}✗ FEHLER:${NC} $relative_path"
        else
            WARNINGS=$((WARNINGS + 1))
            echo -e "${YELLOW}⚠ WARNUNG:${NC} $relative_path"
        fi

        if [ "$VERBOSE" = true ] || [ "$CI_MODE" = true ]; then
            echo "$output" | head -50
            echo ""
        fi
    fi
done

# Zusammenfassung
echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Zusammenfassung${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "Geprüft:   $TOTAL Skripte"
echo -e "${GREEN}Bestanden: $PASSED${NC}"
echo -e "${YELLOW}Warnungen: $WARNINGS${NC}"
echo -e "${RED}Fehler:    $ERRORS${NC}"

# Exit-Code für CI
if [ "$CI_MODE" = true ]; then
    if [ $ERRORS -gt 0 ]; then
        echo ""
        echo -e "${RED}CI-Modus: Fehler gefunden, Exit 1${NC}"
        exit 1
    elif [ $WARNINGS -gt 0 ]; then
        echo ""
        echo -e "${YELLOW}CI-Modus: Warnungen gefunden, Exit 0 (konfigurierbar)${NC}"
        exit 0
    fi
fi

# Hinweise
if [ $ERRORS -gt 0 ] || [ $WARNINGS -gt 0 ]; then
    echo ""
    echo "Tipps zur Behebung:"
    echo "  1. Führe './shellcheck-all.sh --verbose' für Details aus"
    echo "  2. Sieh https://www.shellcheck.net/ für Erklärungen"
    echo "  3. Nutze '# shellcheck disable=SCXXXX' für bewusste Ausnahmen"
fi

echo ""
echo -e "${GREEN}Fertig!${NC}"
