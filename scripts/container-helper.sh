#!/bin/bash
# =============================================================================
# MCI COACHING OS - Container-Hilfs-Skript
# =============================================================================
# Dieses Skript vereinfacht die Arbeit mit den Containern.
#
# Version: 0.9 BETA
# Datum: 23.01.2026
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# =============================================================================
# FÜR SCHÜLER: Was macht dieses Skript?
# =============================================================================
# Container-Management kann kompliziert sein. Dieses Skript fasst häufig
# verwendete Befehle zusammen:
#
#   ./container-helper.sh build    # Container bauen
#   ./container-helper.sh start    # Container starten
#   ./container-helper.sh stop     # Container stoppen
#   ./container-helper.sh logs     # Logs anzeigen
#   ./container-helper.sh clean    # Alles aufräumen
# =============================================================================

set -e

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Projektverzeichnis (relativ zum Skript)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Compose-Befehl (podman-compose oder docker-compose)
if command -v podman-compose &> /dev/null; then
    COMPOSE_CMD="podman-compose"
elif command -v docker-compose &> /dev/null; then
    COMPOSE_CMD="docker-compose"
else
    echo -e "${RED}Fehler: Weder podman-compose noch docker-compose gefunden!${NC}"
    exit 1
fi

# -----------------------------------------------------------------------------
# Hilfsfunktionen
# -----------------------------------------------------------------------------
print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

# -----------------------------------------------------------------------------
# Befehle
# -----------------------------------------------------------------------------
cmd_build() {
    print_header "Container bauen"
    cd "$PROJECT_DIR"
    $COMPOSE_CMD build --no-cache "$@"
    print_success "Container erfolgreich gebaut"
}

cmd_start() {
    print_header "Container starten"
    cd "$PROJECT_DIR"

    # .env erstellen falls nicht vorhanden
    if [[ ! -f .env ]]; then
        print_warning ".env nicht gefunden, erstelle aus .env.example"
        cp .env.example .env 2>/dev/null || true
    fi

    # Netzwerk mit slirp4netns für bessere Kompatibilität
    $COMPOSE_CMD up -d "$@"

    # Ports aus .env lesen
    source "$PROJECT_DIR/.env" 2>/dev/null || true
    FRONTEND_PORT="${FRONTEND_PORT:-8180}"
    BACKEND_PORT="${BACKEND_PORT:-5050}"

    echo ""
    print_success "Container gestartet"
    echo ""
    echo -e "Frontend: ${GREEN}http://localhost:${FRONTEND_PORT}${NC}"
    echo -e "Backend:  ${GREEN}http://localhost:${BACKEND_PORT}${NC}"
    echo ""
    echo "Logs anzeigen: $0 logs"
}

cmd_stop() {
    print_header "Container stoppen"
    cd "$PROJECT_DIR"
    $COMPOSE_CMD down "$@"
    print_success "Container gestoppt"
}

cmd_restart() {
    print_header "Container neu starten"
    cmd_stop
    cmd_start
}

cmd_logs() {
    cd "$PROJECT_DIR"
    $COMPOSE_CMD logs -f "$@"
}

cmd_status() {
    print_header "Container-Status"
    cd "$PROJECT_DIR"
    $COMPOSE_CMD ps
    echo ""

    # Image-Größen anzeigen
    echo -e "${BLUE}Image-Größen:${NC}"
    podman images --format "table {{.Repository}} {{.Tag}} {{.Size}}" 2>/dev/null | grep mci || true
}

cmd_shell() {
    local service="${1:-backend}"
    print_header "Shell in Container: $service"
    cd "$PROJECT_DIR"
    $COMPOSE_CMD exec "$service" /bin/sh
}

cmd_clean() {
    print_header "Aufräumen"
    cd "$PROJECT_DIR"

    echo "Stoppe Container..."
    $COMPOSE_CMD down -v 2>/dev/null || true

    echo "Entferne Images..."
    podman rmi mci-coaching-os-frontend:latest 2>/dev/null || true
    podman rmi mci-coaching-os-backend:latest 2>/dev/null || true

    echo "Entferne unbenutzte Daten..."
    podman system prune -f 2>/dev/null || true

    print_success "Aufräumen abgeschlossen"
}

cmd_test() {
    print_header "Container testen"
    cd "$PROJECT_DIR"

    # Container starten falls nicht laufend
    if ! $COMPOSE_CMD ps | grep -q "Up"; then
        cmd_start
        sleep 3
    fi

    # Ports aus .env lesen
    source "$PROJECT_DIR/.env" 2>/dev/null || true
    FRONTEND_PORT="${FRONTEND_PORT:-8180}"
    BACKEND_PORT="${BACKEND_PORT:-5050}"

    echo "Teste Frontend (Port $FRONTEND_PORT)..."
    if curl -s -o /dev/null -w "%{http_code}" http://localhost:$FRONTEND_PORT/ | grep -q "200"; then
        print_success "Frontend erreichbar (HTTP 200)"
    else
        print_error "Frontend nicht erreichbar"
    fi

    echo "Teste Backend (Port $BACKEND_PORT)..."
    if curl -s http://localhost:$BACKEND_PORT/login | grep -q "hostname"; then
        print_success "Backend /login funktioniert"
    else
        print_error "Backend nicht erreichbar"
    fi

    echo ""
    print_success "Tests abgeschlossen"
}

cmd_lint() {
    print_header "ShellCheck Validierung"

    if command -v shellcheck &> /dev/null; then
        "${SCRIPT_DIR}/shellcheck-all.sh" "$@"
    else
        # Fallback: ShellCheck im Container ausführen
        print_warning "ShellCheck nicht lokal installiert, nutze Container..."
        podman run --rm -v "${PROJECT_DIR}:/mnt:ro" \
            docker.io/koalaman/shellcheck:stable \
            /mnt/scripts/**/*.sh
    fi
}

cmd_help() {
    echo "MCI Coaching OS - Container-Hilfs-Skript"
    echo ""
    echo "Verwendung: $0 <befehl> [optionen]"
    echo ""
    echo "Befehle:"
    echo "  build   [service]  Container bauen (optional: nur einen Service)"
    echo "  start   [service]  Container starten"
    echo "  stop               Container stoppen"
    echo "  restart            Container neu starten"
    echo "  logs    [service]  Logs anzeigen (Ctrl+C zum Beenden)"
    echo "  status             Status und Image-Größen anzeigen"
    echo "  shell   [service]  Shell im Container öffnen (Standard: backend)"
    echo "  test               Frontend und Backend testen"
    echo "  lint               Shell-Skripte mit ShellCheck prüfen"
    echo "  clean              Alle Container und Images entfernen"
    echo "  help               Diese Hilfe anzeigen"
    echo ""
    echo "Beispiele:"
    echo "  $0 build                    # Alle Container bauen"
    echo "  $0 start                    # Alle Container starten"
    echo "  $0 logs backend             # Nur Backend-Logs"
    echo "  $0 shell frontend           # Shell im Frontend-Container"
}

# -----------------------------------------------------------------------------
# Hauptprogramm
# -----------------------------------------------------------------------------
case "${1:-help}" in
    build)   shift; cmd_build "$@" ;;
    start)   shift; cmd_start "$@" ;;
    stop)    shift; cmd_stop "$@" ;;
    restart) shift; cmd_restart "$@" ;;
    logs)    shift; cmd_logs "$@" ;;
    status)  shift; cmd_status "$@" ;;
    shell)   shift; cmd_shell "$@" ;;
    test)    shift; cmd_test "$@" ;;
    lint)    shift; cmd_lint "$@" ;;
    clean)   shift; cmd_clean "$@" ;;
    help|--help|-h) cmd_help ;;
    *)
        print_error "Unbekannter Befehl: $1"
        echo ""
        cmd_help
        exit 1
        ;;
esac
