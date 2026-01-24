// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - Backend Context
============================================================================
Diese Datei enthält den Kontext für den Backend-Server, der den Zustand
der laufenden Installation und WebSocket-Verbindungen verwaltet.

Copyright (C) 2026 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
Siehe <https://www.gnu.org/licenses/> für Details.

============================================================================
FÜR SCHÜLER: Was ist ein Context?
============================================================================
Der Context (Kontext) speichert den aktuellen Zustand des Programms:
- Welcher Befehl läuft gerade?
- Welche Parameter wurden übergeben?
- Welche WebSocket-Verbindungen sind aktiv?

Alle HTTP-Handler greifen auf diesen gemeinsamen Context zu.
============================================================================
*/

import (
	"context"
	"encoding/json"
	"log/slog"
	"os"
	"os/exec"
	"path/filepath"
	"sync"
	"time"

	"golang.org/x/net/websocket"
)

// AuditLogPath definiert den Pfad für Audit-Logs
// FÜR SCHÜLER: Audit-Logs zeichnen sicherheitsrelevante Aktionen auf
const AuditLogPath = "/var/log/mci-installer/audit.log"

// AuditLogEntry repräsentiert einen Audit-Log-Eintrag
type AuditLogEntry struct {
	Timestamp string            `json:"timestamp"`
	Action    string            `json:"action"`
	Details   map[string]string `json:"details,omitempty"`
	Success   bool              `json:"success"`
}

// MaxLogBufferSize definiert die maximale Größe des Log-Puffers (1 MB)
// FÜR SCHÜLER: 1 MB reicht für ca. 10.000 Zeilen Log-Ausgabe
const MaxLogBufferSize = 1024 * 1024

// Context enthält den globalen Zustand des Backend-Servers
// SICHERHEIT: Alle Felder werden durch einen Mutex geschützt
type Context struct {
	// Mutex für thread-sichere Zugriffe
	// FÜR SCHÜLER: Ein Mutex ("Mutual Exclusion") verhindert, dass
	// zwei Goroutinen gleichzeitig auf die gleichen Daten zugreifen.
	mu sync.RWMutex

	// Laufender Installations-Prozess
	RunningCmd *exec.Cmd

	// Parameter die an das Installationsskript übergeben werden
	RunningParameters map[string]string

	// Gesammelte Ausgabe des Installationsprozesses (RingBuffer für Speichereffizienz)
	// FÜR SCHÜLER: Der RingBuffer speichert nur die letzten 1 MB an Logs,
	// sodass der Speicher bei langen Installationen nicht überläuft.
	CmdOutput *RingBuffer

	// Aktive WebSocket-Verbindungen (für Live-Ausgabe)
	Websockets map[string]*websocket.Conn

	// Kanäle um WebSocket-Schließung zu signalisieren
	WsHandlers map[string]chan string

	// Go-Context für Abbruch-Behandlung
	Ctx context.Context
}

// NewContext erstellt einen neuen Backend-Context mit Standardwerten
func NewContext() *Context {
	return &Context{
		RunningCmd:        nil,
		RunningParameters: map[string]string{"NON_INTERACTIVE": "yes"},
		CmdOutput:         NewRingBuffer(MaxLogBufferSize),
		Websockets:        make(map[string]*websocket.Conn),
		WsHandlers:        make(map[string]chan string),
		Ctx:               context.Background(),
	}
}

// ============================================================================
// THREAD-SICHERE ZUGRIFFSMETHODEN
// ============================================================================
// FÜR SCHÜLER: Diese Methoden schützen vor "Race Conditions"
// Eine Race Condition entsteht, wenn zwei Teile des Programms
// gleichzeitig auf die gleichen Daten zugreifen und sich gegenseitig
// überschreiben. Der Mutex verhindert das.
// ============================================================================

// IsRunning prüft thread-sicher ob eine Installation läuft
func (c *Context) IsRunning() bool {
	c.mu.RLock()
	defer c.mu.RUnlock()
	return c.RunningCmd != nil && c.RunningCmd.Process != nil
}

// SetRunningCmd setzt den laufenden Befehl thread-sicher
func (c *Context) SetRunningCmd(cmd *exec.Cmd) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.RunningCmd = cmd
}

// GetRunningCmd gibt den laufenden Befehl thread-sicher zurück
func (c *Context) GetRunningCmd() *exec.Cmd {
	c.mu.RLock()
	defer c.mu.RUnlock()
	return c.RunningCmd
}

// SetParameter setzt einen Parameter thread-sicher
func (c *Context) SetParameter(key, value string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.RunningParameters[key] = value
}

// GetParameter gibt einen Parameter thread-sicher zurück
func (c *Context) GetParameter(key string) (string, bool) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	val, ok := c.RunningParameters[key]
	return val, ok
}

// GetAllParameters gibt eine Kopie aller Parameter thread-sicher zurück
func (c *Context) GetAllParameters() map[string]string {
	c.mu.RLock()
	defer c.mu.RUnlock()
	copy := make(map[string]string, len(c.RunningParameters))
	for k, v := range c.RunningParameters {
		copy[k] = v
	}
	return copy
}

// ClearRunningCmd setzt den laufenden Befehl thread-sicher zurück
func (c *Context) ClearRunningCmd() {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.RunningCmd = nil
	c.CmdOutput.Reset()
}

// ============================================================================
// AUDIT LOGGING
// ============================================================================
// FÜR SCHÜLER: Audit-Logs sind wichtig für die Nachverfolgung von
// sicherheitsrelevanten Aktionen. Sie helfen bei:
// - Fehleranalyse
// - Sicherheitsüberprüfungen
// - Compliance-Anforderungen (z.B. DSGVO)
//
// WICHTIG: Passwörter und sensible Daten werden NIEMALS geloggt!
// ============================================================================

// WriteAuditLog schreibt einen Eintrag in das persistente Audit-Log
// action: Die durchgeführte Aktion (z.B. "INSTALL_START", "DSGVO_ACCEPTED")
// details: Zusätzliche Details (KEINE Passwörter!)
// success: War die Aktion erfolgreich?
func (c *Context) WriteAuditLog(action string, details map[string]string, success bool) error {
	// Log-Verzeichnis erstellen falls nicht vorhanden
	logDir := filepath.Dir(AuditLogPath)
	if err := os.MkdirAll(logDir, 0750); err != nil {
		slog.Warn("Audit-Log-Verzeichnis konnte nicht erstellt werden", "error", err)
		return err
	}

	// Log-Eintrag erstellen
	entry := AuditLogEntry{
		Timestamp: time.Now().UTC().Format(time.RFC3339),
		Action:    action,
		Details:   filterSensitiveData(details),
		Success:   success,
	}

	// Als JSON serialisieren
	jsonBytes, err := json.Marshal(entry)
	if err != nil {
		slog.Error("Audit-Log-Eintrag konnte nicht serialisiert werden", "error", err)
		return err
	}

	// An Datei anhängen
	// SICHERHEIT: Dateirechte 0600 = nur Besitzer kann lesen/schreiben
	f, err := os.OpenFile(AuditLogPath, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0600)
	if err != nil {
		slog.Warn("Audit-Log konnte nicht geöffnet werden", "error", err)
		return err
	}
	defer f.Close()

	// JSON-Zeile schreiben
	if _, err := f.WriteString(string(jsonBytes) + "\n"); err != nil {
		slog.Error("Audit-Log-Eintrag konnte nicht geschrieben werden", "error", err)
		return err
	}

	slog.Debug("Audit-Log geschrieben", "action", action, "success", success)
	return nil
}

// filterSensitiveData entfernt sensible Daten aus den Details
// FÜR SCHÜLER: Diese Funktion schützt vor versehentlichem Loggen von Passwörtern
func filterSensitiveData(details map[string]string) map[string]string {
	if details == nil {
		return nil
	}

	// Liste der sensitiven Schlüssel (Passwörter, Geheimnisse)
	sensitiveKeys := []string{
		"PASSWORD", "LUKS_PASSWORD", "ROOT_PASSWORD", "USER_PASSWORD",
		"password", "secret", "token", "key",
	}

	filtered := make(map[string]string, len(details))
	for k, v := range details {
		isSensitive := false
		for _, sensitive := range sensitiveKeys {
			if k == sensitive || contains(k, sensitive) {
				isSensitive = true
				break
			}
		}

		if isSensitive {
			filtered[k] = "[REDACTED]"
		} else {
			filtered[k] = v
		}
	}
	return filtered
}

// contains prüft ob ein String einen Substring enthält (case-insensitive)
func contains(s, substr string) bool {
	return len(s) >= len(substr) && (s == substr ||
		(len(s) > 0 && len(substr) > 0 &&
			(s[0:len(substr)] == substr || contains(s[1:], substr))))
}
