# =============================================================================
# MCI COACHING OS - Makefile
# =============================================================================
# Zentrale Build-Automatisierung für alle Komponenten
#
# Verwendung:
#   make help        - Zeigt alle verfügbaren Befehle
#   make all         - Baut Backend und Frontend
#   make test        - Führt alle Tests aus
#   make clean       - Räumt Build-Artefakte auf
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
# =============================================================================

# Variablen
BACKEND_DIR := backend
FRONTEND_DIR := frontend
BINARY_NAME := mci-installer
GO_VERSION := 1.25.6

# Farben für Ausgabe
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

.PHONY: all backend frontend test test-backend test-frontend \
        clean lint shellcheck coverage help \
        docker-build docker-up docker-down

# =============================================================================
# HAUPTZIELE
# =============================================================================

## all: Baut Backend und Frontend
all: backend frontend
	@echo "$(GREEN)✓ Build abgeschlossen$(NC)"

## help: Zeigt diese Hilfe an
help:
	@echo "MCI Coaching OS - Build-System"
	@echo ""
	@echo "Verfügbare Befehle:"
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/## /  /'
	@echo ""
	@echo "Beispiele:"
	@echo "  make all          - Baut alles"
	@echo "  make test         - Führt alle Tests aus"
	@echo "  make coverage     - Erstellt Coverage-Report"

# =============================================================================
# BACKEND (Go)
# =============================================================================

## backend: Kompiliert das Go-Backend
backend:
	@echo "$(YELLOW)→ Baue Backend...$(NC)"
	cd $(BACKEND_DIR) && \
		CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
		go build -v -ldflags="-s -w" -o $(BINARY_NAME) ./cmd/installer/
	@echo "$(GREEN)✓ Backend gebaut: $(BACKEND_DIR)/$(BINARY_NAME)$(NC)"

## test-backend: Führt Go-Tests aus
test-backend:
	@echo "$(YELLOW)→ Teste Backend...$(NC)"
	cd $(BACKEND_DIR) && go test -v ./...
	@echo "$(GREEN)✓ Backend-Tests erfolgreich$(NC)"

## coverage: Erstellt Test-Coverage Report
coverage:
	@echo "$(YELLOW)→ Erstelle Coverage-Report...$(NC)"
	cd $(BACKEND_DIR) && go test -coverprofile=coverage.out ./...
	cd $(BACKEND_DIR) && go tool cover -html=coverage.out -o coverage.html
	@echo "$(GREEN)✓ Coverage-Report: $(BACKEND_DIR)/coverage.html$(NC)"

## lint-backend: Prüft Go-Code mit go vet
lint-backend:
	@echo "$(YELLOW)→ Prüfe Backend-Code...$(NC)"
	cd $(BACKEND_DIR) && go vet ./...
	@echo "$(GREEN)✓ Backend-Lint erfolgreich$(NC)"

# =============================================================================
# FRONTEND (Vue.js)
# =============================================================================

## frontend: Baut das Vue.js-Frontend
frontend:
	@echo "$(YELLOW)→ Baue Frontend...$(NC)"
	cd $(FRONTEND_DIR) && npm ci && npm run build
	@echo "$(GREEN)✓ Frontend gebaut: $(FRONTEND_DIR)/dist/$(NC)"

## test-frontend: Führt Frontend-Tests aus (wenn vorhanden)
test-frontend:
	@echo "$(YELLOW)→ Teste Frontend...$(NC)"
	@if [ -f $(FRONTEND_DIR)/package.json ] && grep -q '"test"' $(FRONTEND_DIR)/package.json; then \
		cd $(FRONTEND_DIR) && npm test; \
	else \
		echo "$(YELLOW)⚠ Keine Frontend-Tests konfiguriert$(NC)"; \
	fi

## lint-frontend: Prüft Frontend-Code mit ESLint
lint-frontend:
	@echo "$(YELLOW)→ Prüfe Frontend-Code...$(NC)"
	@if [ -f $(FRONTEND_DIR)/package.json ] && grep -q '"lint"' $(FRONTEND_DIR)/package.json; then \
		cd $(FRONTEND_DIR) && npm run lint; \
	else \
		echo "$(YELLOW)⚠ Kein Linter konfiguriert$(NC)"; \
	fi

# =============================================================================
# SHELL-SKRIPTE
# =============================================================================

## shellcheck: Prüft alle Shell-Skripte
shellcheck:
	@echo "$(YELLOW)→ Prüfe Shell-Skripte...$(NC)"
	./scripts/shellcheck-all.sh
	@echo "$(GREEN)✓ ShellCheck erfolgreich$(NC)"

# =============================================================================
# CONTAINER
# =============================================================================

## docker-build: Baut alle Container-Images
docker-build:
	@echo "$(YELLOW)→ Baue Container...$(NC)"
	podman-compose build
	@echo "$(GREEN)✓ Container gebaut$(NC)"

## docker-up: Startet alle Container
docker-up:
	@echo "$(YELLOW)→ Starte Container...$(NC)"
	podman-compose up -d
	@echo "$(GREEN)✓ Container gestartet$(NC)"
	@echo "  Backend:  http://localhost:5050"
	@echo "  Frontend: http://localhost:8180"

## docker-down: Stoppt alle Container
docker-down:
	@echo "$(YELLOW)→ Stoppe Container...$(NC)"
	podman-compose down
	@echo "$(GREEN)✓ Container gestoppt$(NC)"

## docker-logs: Zeigt Container-Logs
docker-logs:
	podman-compose logs -f

# =============================================================================
# KOMBINIERTE ZIELE
# =============================================================================

## test: Führt alle Tests aus
test: test-backend shellcheck
	@echo "$(GREEN)✓ Alle Tests erfolgreich$(NC)"

## lint: Führt alle Linter aus
lint: lint-backend shellcheck
	@echo "$(GREEN)✓ Alle Linter erfolgreich$(NC)"

## clean: Räumt Build-Artefakte auf
clean:
	@echo "$(YELLOW)→ Räume auf...$(NC)"
	rm -f $(BACKEND_DIR)/$(BINARY_NAME)
	rm -f $(BACKEND_DIR)/opinionated-installer
	rm -f $(BACKEND_DIR)/coverage.out
	rm -f $(BACKEND_DIR)/coverage.html
	rm -rf $(FRONTEND_DIR)/dist
	rm -rf $(FRONTEND_DIR)/node_modules/.cache
	@echo "$(GREEN)✓ Aufgeräumt$(NC)"

## dev: Startet Entwicklungsumgebung
dev:
	@echo "$(YELLOW)→ Starte Entwicklungsumgebung...$(NC)"
	@echo "Backend und Frontend in separaten Terminals starten:"
	@echo "  Terminal 1: cd backend && go run ./cmd/installer/ backend"
	@echo "  Terminal 2: cd frontend && npm run dev"

## security: Führt Sicherheitsprüfungen durch
security:
	@echo "$(YELLOW)→ Sicherheitsprüfung...$(NC)"
	cd $(BACKEND_DIR) && go install golang.org/x/vuln/cmd/govulncheck@latest
	cd $(BACKEND_DIR) && govulncheck ./...
	cd $(FRONTEND_DIR) && npm audit
	@echo "$(GREEN)✓ Sicherheitsprüfung abgeschlossen$(NC)"

# =============================================================================
# RELEASE
# =============================================================================

## release: Erstellt Release-Artefakte
release: clean all test
	@echo "$(YELLOW)→ Erstelle Release...$(NC)"
	mkdir -p build/release
	cp $(BACKEND_DIR)/$(BINARY_NAME) build/release/
	cp -r $(FRONTEND_DIR)/dist build/release/frontend
	@echo "$(GREEN)✓ Release erstellt: build/release/$(NC)"
