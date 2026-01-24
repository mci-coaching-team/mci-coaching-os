# MCI Coaching OS - Optimierungs-Projektplan

**Erstellt:** 2026-01-24
**Ziel:** Produktionsreife und vollständige Compliance

---

## Übersicht

```
┌─────────────────────────────────────────────────────────────────┐
│                    OPTIMIERUNGS-ROADMAP                         │
├─────────────────────────────────────────────────────────────────┤
│  Phase 1: Kritische Sicherheit          │ Woche 1   │ KRITISCH │
│  Phase 2: Compliance & Qualität         │ Woche 2   │ HOCH     │
│  Phase 3: Lerneinheiten                 │ Woche 3-4 │ MITTEL   │
│  Phase 4: Optimierung & Nice-to-Have    │ Monat 2   │ NIEDRIG  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Phase 1: Kritische Sicherheit (5 Arbeitstage)

### Tag 1: Passwort-Sicherheit & DSGVO-Backend

#### Aufgabe 1.1: Hardcoded Passwort entfernen
**Datei:** `make_image.sh`
**Problem:** Zeile 657 enthält `echo "root:live"` - hardcodiertes Passwort
**Lösung:**
```bash
# VORHER:
echo "root:live" > ${target}/tmp/passwd

# NACHHER:
LIVE_PASSWORD="${LIVE_PASSWORD:-$(openssl rand -base64 12)}"
echo "root:${LIVE_PASSWORD}" > ${target}/tmp/passwd
chmod 600 ${target}/tmp/passwd
```

**Schritte:**
1. [ ] Variable `LIVE_PASSWORD` in `00_config.sh` definieren
2. [ ] Passwort-Generierung mit `openssl rand` implementieren
3. [ ] Temporäre Datei mit `chmod 600` schützen
4. [ ] Passwort nach Verwendung löschen
5. [ ] Dokumentation aktualisieren

---

#### Aufgabe 1.2: ACCEPT_DSGVO Backend-Validierung
**Datei:** `backend/internal/api/handlers.go`
**Problem:** DSGVO-Zustimmung wird nur im Frontend geprüft
**Lösung:**
```go
// In Install() Funktion nach Zeile 288 einfügen:
func (c *Context) Install(w http.ResponseWriter, r *http.Request) {
    // ... bestehender Code ...

    // DSGVO-Zustimmung validieren (MUSS vor Installation geprüft werden)
    dsgvoAccepted := c.GetParameter("ACCEPT_DSGVO")
    if dsgvoAccepted != "true" {
        slog.Error("DSGVO-Zustimmung fehlt oder ungültig")
        http.Error(w, "Datenschutz-Zustimmung erforderlich", http.StatusBadRequest)
        return
    }

    // ... Rest der Funktion ...
}
```

**Schritte:**
1. [ ] Validierung in `Install()` hinzufügen
2. [ ] Deutsche Fehlermeldung zurückgeben
3. [ ] Test in `handlers_test.go` hinzufügen
4. [ ] Frontend-Fehlerbehandlung prüfen

---

### Tag 2: Input-Validierung & ShellCheck CI

#### Aufgabe 1.3: DISK-Validierung in make_image.sh
**Datei:** `make_image.sh`
**Problem:** Keine Validierung des `$DISK` Parameters
**Lösung:**
```bash
# Nach Zeile 45 einfügen:
validate_disk() {
    local disk="$1"

    # Regex für erlaubte Geräte-Pfade
    if [[ ! "$disk" =~ ^/dev/(sd[a-z]+|nvme[0-9]+n[0-9]+|vd[a-z]+|loop[0-9]+)$ ]]; then
        error "Ungültiger Geräte-Pfad: $disk"
        error "Erlaubt: /dev/sd*, /dev/nvme*, /dev/vd*, /dev/loop*"
        exit 1
    fi

    # Prüfen ob Gerät existiert
    if [[ ! -b "$disk" ]]; then
        error "Gerät existiert nicht: $disk"
        exit 1
    fi

    success "Zielgerät validiert: $disk"
}

# Aufrufen vor Verwendung:
validate_disk "${DISK}"
```

**Schritte:**
1. [ ] Funktion `validate_disk()` erstellen
2. [ ] Regex für erlaubte Pfade definieren
3. [ ] Existenzprüfung hinzufügen
4. [ ] Vor `wipefs` aufrufen
5. [ ] ShellCheck-Direktiven hinzufügen

---

#### Aufgabe 1.4: ShellCheck in GitHub Actions
**Datei:** `.github/workflows/build.yml`
**Problem:** ShellCheck wird nicht in CI ausgeführt
**Lösung:**
```yaml
# Neuer Job nach build-web-gui:
  shellcheck:
    runs-on: ubuntu-latest
    name: ShellCheck Validierung
    steps:
      - uses: actions/checkout@v4

      - name: ShellCheck installieren
        run: sudo apt-get update && sudo apt-get install -y shellcheck

      - name: Shell-Skripte prüfen
        run: ./scripts/shellcheck-all.sh --ci

      - name: Ergebnis anzeigen
        if: failure()
        run: echo "ShellCheck hat Fehler gefunden. Bitte beheben."
```

**Schritte:**
1. [ ] Job `shellcheck` in build.yml hinzufügen
2. [ ] `--ci` Flag in shellcheck-all.sh implementieren
3. [ ] Test mit Pull Request
4. [ ] Badge in README hinzufügen

---

### Tag 3: Security-Scanning & Audit-Logs

#### Aufgabe 1.5: Trivy Container-Scanning
**Datei:** `.github/workflows/build.yml`
**Problem:** Keine Vulnerability-Scans für Container-Images
**Lösung:**
```yaml
  security-scan:
    runs-on: ubuntu-latest
    needs: [build-backend]
    name: Security Scanning
    steps:
      - uses: actions/checkout@v4

      - name: Trivy installieren
        run: |
          sudo apt-get install -y wget apt-transport-https gnupg lsb-release
          wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | sudo apt-key add -
          echo deb https://aquasecurity.github.io/trivy-repo/deb $(lsb_release -sc) main | sudo tee -a /etc/apt/sources.list.d/trivy.list
          sudo apt-get update && sudo apt-get install -y trivy

      - name: Backend Container bauen
        run: podman build -t mci-backend:test -f backend/Containerfile backend/

      - name: Trivy Scan
        run: trivy image --exit-code 1 --severity HIGH,CRITICAL mci-backend:test
```

**Schritte:**
1. [ ] Trivy-Installation in CI
2. [ ] Container-Build vor Scan
3. [ ] Exit-Code bei HIGH/CRITICAL
4. [ ] Scan-Report als Artifact speichern

---

#### Aufgabe 1.6: Persistente Audit-Logs
**Datei:** `backend/internal/api/context.go`
**Problem:** Logs nur im RingBuffer (1 MB), gehen verloren
**Lösung:**
```go
// Neue Funktion für persistentes Logging:
func (c *Context) WriteAuditLog(action string, details map[string]string) error {
    logFile := "/var/log/mci-installer/audit.log"

    // Log-Eintrag erstellen
    entry := map[string]interface{}{
        "timestamp": time.Now().UTC().Format(time.RFC3339),
        "action":    action,
        "details":   details,
    }

    // JSON-Zeile schreiben
    jsonBytes, err := json.Marshal(entry)
    if err != nil {
        return err
    }

    // Append to file
    f, err := os.OpenFile(logFile, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0600)
    if err != nil {
        return err
    }
    defer f.Close()

    _, err = f.WriteString(string(jsonBytes) + "\n")
    return err
}
```

**Schritte:**
1. [ ] Funktion `WriteAuditLog()` implementieren
2. [ ] Log-Verzeichnis in Installer erstellen
3. [ ] Bei kritischen Aktionen aufrufen (Install, Clear)
4. [ ] Log-Rotation konfigurieren (logrotate.d)
5. [ ] Passwörter NICHT loggen

---

### Tag 4: TUI Error Handling

#### Aufgabe 1.7: panic() durch error ersetzen
**Datei:** `backend/internal/tui/tui.go`
**Problem:** 4x `panic()` statt ordentliches Error Handling
**Lösung:**
```go
// VORHER:
func (m *Model) FetchData() {
    // ...
    if err != nil {
        panic(fmt.Sprintf("Fehler: %v", err))
    }
}

// NACHHER:
func (m *Model) FetchData() error {
    // ...
    if err != nil {
        return fmt.Errorf("Fehler beim Abrufen der Daten: %w", err)
    }
    return nil
}

// Aufruf anpassen:
if err := m.FetchData(); err != nil {
    m.ShowError(err.Error())
    return
}
```

**Schritte:**
1. [ ] Alle `panic()` Aufrufe finden (4 Stellen)
2. [ ] Funktionen auf `error` Return-Type umstellen
3. [ ] Aufrufer anpassen
4. [ ] Error-Dialog in TUI anzeigen
5. [ ] Tests aktualisieren

---

### Tag 5: Tests & Verifikation

#### Aufgabe 1.8: Verifikation Phase 1
**Checkliste:**
```bash
# 1. ShellCheck
./scripts/shellcheck-all.sh
# Erwartung: 0 Fehler, 0 Warnungen

# 2. Go Tests
cd backend && go test -v ./...
# Erwartung: Alle Tests bestanden

# 3. Frontend Build
cd frontend && npm run build
# Erwartung: Keine Warnungen

# 4. DSGVO-Test
curl -X POST http://localhost:5000/install \
  -d "DISK=/dev/sda&USERNAME=test"
# Erwartung: 400 "Datenschutz-Zustimmung erforderlich"

# 5. Disk-Validierung Test
DISK="/etc/passwd" ./make_image.sh
# Erwartung: Fehler "Ungültiger Geräte-Pfad"
```

---

## Phase 2: Compliance & Qualität (5 Arbeitstage)

### Tag 1: Datenschutzerklärung

#### Aufgabe 2.1: Datenschutzerklärung erweitern
**Datei:** `frontend/src/components/DsgvoDialog.vue`
**Hinzufügen:**
- Vollständige Kontaktadresse des Verantwortlichen
- Datenschutzbeauftragter (falls vorhanden)
- Link zu externer Privacy Policy
- Information über System-Logs
- Erklärung Master-Passwort

---

### Tag 2: Frontend-Verbesserungen

#### Aufgabe 2.2: Error Handling in fetch()
**Datei:** `frontend/src/App.vue`
**Problem:** Fehler werden teilweise ignoriert

#### Aufgabe 2.3: ARIA-Labels hinzufügen
**Datei:** `frontend/src/App.vue`
**Hinzufügen:**
```html
<div role="alert" v-if="error_message">{{ error_message }}</div>
<input aria-describedby="hostname-hint" ...>
<span id="hostname-hint" class="validation-hint">...</span>
```

---

### Tag 3: CI/CD-Erweiterungen

#### Aufgabe 2.4: npm audit Integration
**Datei:** `.github/workflows/build.yml`
```yaml
- name: Security Audit
  run: npm audit --audit-level=high
```

#### Aufgabe 2.5: Container Security Context
**Datei:** `podman-compose.yml`
```yaml
backend:
  security_opt:
    - no-new-privileges:true
  cap_drop:
    - ALL
  read_only: true
```

---

### Tag 4: Dependency-Updates

#### Aufgabe 2.6: Go Dependencies aktualisieren
```bash
cd backend
go get -u ./...
go mod tidy
go test -v ./...
```

---

### Tag 5: Dokumentation

#### Aufgabe 2.7: Löschungs-Dokumentation (DSGVO Art. 17)
**Datei:** `docs/DATENSCHUTZ-LOESCHUNG.md`
Erstellen: Anleitung zur Datenlöschung

---

## Phase 3: Lerneinheiten (10 Arbeitstage)

### Woche 1: Datenbanken & Netzwerke

| Tag | Aufgabe | Datei |
|-----|---------|-------|
| 1-2 | Datenbanken: Normalisierung, Datentypen | 05-datenbanken/README.md |
| 3-4 | Netzwerke: DNS, DHCP, Sicherheit | 06-netzwerke/README.md |
| 5 | Review & Korrektur | - |

### Woche 2: Python & Projekt

| Tag | Aufgabe | Datei |
|-----|---------|-------|
| 1-2 | Python: Dictionaries, Datei-I/O | 03-python/README.md |
| 3-4 | Übergreifendes Abschlussprojekt | 07-projekt/README.md |
| 5 | Review durch Lehrkraft | - |

---

## Phase 4: Optimierung (Fortlaufend)

### Backlog

| Priorität | Aufgabe | Aufwand |
|-----------|---------|---------|
| MITTEL | WebSocket-Tests | 4h |
| MITTEL | Integration Tests | 8h |
| NIEDRIG | Shell Timeouts | 1h |
| NIEDRIG | Log-Rotation | 2h |
| NIEDRIG | Multi-Arch Container | 4h |
| NIEDRIG | Helm Charts | 8h |

---

## Erfolgskriterien

### Phase 1 abgeschlossen wenn:
- [ ] Keine hardcodierten Passwörter
- [ ] ACCEPT_DSGVO im Backend validiert
- [ ] DISK-Validierung aktiv
- [ ] ShellCheck in CI/CD grün
- [ ] Trivy findet keine HIGH/CRITICAL
- [ ] Audit-Logs persistent

### Phase 2 abgeschlossen wenn:
- [ ] Datenschutzerklärung vollständig
- [ ] ARIA-Labels vorhanden
- [ ] npm audit in CI/CD
- [ ] Dependencies aktuell

### Phase 3 abgeschlossen wenn:
- [ ] Alle Lerneinheiten erweitert
- [ ] Von Lehrkraft abgenommen
- [ ] Quiz-Fragen geprüft

---

## Ressourcen

- **DevOps:** 40h (Phase 1-2)
- **Backend:** 20h (Phase 1-2)
- **Frontend:** 10h (Phase 2)
- **Pädagoge:** 40h (Phase 3)
- **Compliance:** 10h (Phase 2)

**Gesamt: ~120 Arbeitsstunden**

---

## Risiken & Mitigationen

| Risiko | Mitigation |
|--------|------------|
| CI/CD bricht bestehende Builds | Feature-Branches verwenden |
| Dependency-Update bricht Code | Vor Merge testen |
| Lerneinheiten zu komplex | Feedback von Testschülern |

---

**Plan erstellt:** 2026-01-24
**Nächste Review:** Nach Phase 1
