// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - HTTP-Handler
============================================================================
Diese Datei enthält die HTTP-Handler für die REST-API.

Copyright (C) 2026 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was sind HTTP-Handler?
============================================================================
Ein Handler ist eine Funktion, die aufgerufen wird, wenn jemand eine
bestimmte URL aufruft. Zum Beispiel:

  /login         → Login Handler  (Systeminfos holen)
  /block_devices → GetBlockDevices (Festplatten auflisten)
  /install       → Install Handler (Installation starten)

Der Handler verarbeitet die Anfrage und sendet eine Antwort zurück.
============================================================================
*/

import (
	"log/slog"
	"net/http"
	"os"
	"regexp"
	"strconv"
	"strings"
)

// ============================================================================
// INPUT-VALIDIERUNG (SICHERHEIT)
// ============================================================================
// FÜR SCHÜLER: Warum ist Eingabe-Validierung wichtig?
// Benutzer können absichtlich oder versehentlich gefährliche Eingaben senden.
// Ein Angreifer könnte versuchen, Befehle einzuschleusen (Injection).
// Deshalb prüfen wir ALLE Eingaben, bevor wir sie verwenden.
// ============================================================================

// Reguläre Ausdrücke für Validierung (werden einmal kompiliert)
var (
	// Erlaubte Geräte-Pfade: /dev/sda, /dev/nvme0n1, /dev/mapper/name
	devicePathRegex = regexp.MustCompile(`^/dev/(sd[a-z]+|nvme\d+n\d+(p\d+)?|mapper/[a-zA-Z0-9_-]+)$`)

	// Erlaubte Benutzernamen: Kleinbuchstaben, Zahlen, Unterstrich
	usernameRegex = regexp.MustCompile(`^[a-z_][a-z0-9_-]{0,31}$`)

	// Erlaubte Hostnamen: RFC 1123 konform
	hostnameRegex = regexp.MustCompile(`^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$`)
)

// reservedUsernames enthält Benutzernamen die nicht verwendet werden dürfen
var reservedUsernames = map[string]bool{
	"root": true, "daemon": true, "bin": true, "sys": true,
	"sync": true, "games": true, "man": true, "lp": true,
	"mail": true, "news": true, "uucp": true, "proxy": true,
	"www-data": true, "backup": true, "list": true, "nobody": true,
}

// ============================================================================
// ERLAUBTE UMGEBUNGSVARIABLEN (WHITELIST)
// ============================================================================
// FÜR SCHÜLER: Warum eine Whitelist?
// Ohne Whitelist könnte ein Angreifer beliebige Umgebungsvariablen setzen,
// z.B. PATH=/tmp/malware oder LD_PRELOAD=/evil.so, um Schadcode einzuschleusen.
// Mit einer Whitelist akzeptieren wir NUR bekannte, sichere Parameter.
// ============================================================================

// allowedEnvVars definiert alle erlaubten Umgebungsvariablen für die Installation
var allowedEnvVars = map[string]bool{
	// Zielgerät
	"DISK":        true,
	"TARGET_DISK": true,

	// Benutzer-Einstellungen
	"USERNAME":       true,
	"USER_NAME":      true,
	"USER_FULL_NAME": true,
	"USER_PASSWORD":  true,
	"ROOT_PASSWORD":  true,

	// Verschlüsselung
	"LUKS_PASSWORD": true,
	"DISABLE_LUKS":  true,
	"ENABLE_TPM":    true,

	// SecureBoot / MOK
	"ENABLE_MOK_SIGNED_UKI": true,
	"MOK_ENROLL_PASSWORD":   true,

	// System-Konfiguration
	"HOSTNAME":  true,
	"HOST_NAME": true,
	"TIMEZONE":  true,
	"SWAP_SIZE": true,
	"LOCALE":    true,
	"KEYMAP":    true,

	// Software-Optionen
	"NVIDIA_PACKAGE": true,
	"ENABLE_CUDA":    true,
	"ENABLE_POPCON":  true,
	"ENABLE_FLATHUB": true,

	// MCI-spezifische Einstellungen
	"SCHOOL_NAME":           true,
	"ENABLE_LEARNING_UNITS": true,
	"ACCEPT_DSGVO":          true,

	// Installations-Modi
	"NON_INTERACTIVE": true,
	"AUTO_INSTALL":    true,
	"MCI_MODE":        true,
}

// validateDevicePath prüft ob ein Geräte-Pfad gültig ist
func validateDevicePath(path string) bool {
	if path == "" {
		return false
	}
	return devicePathRegex.MatchString(path)
}

// validateUsername prüft ob ein Benutzername gültig ist
func validateUsername(username string) bool {
	if username == "" || len(username) > 32 {
		return false
	}
	if !usernameRegex.MatchString(username) {
		return false
	}
	return !reservedUsernames[username]
}

// validateHostname prüft ob ein Hostname gültig ist
func validateHostname(hostname string) bool {
	if hostname == "" || len(hostname) > 63 {
		return false
	}
	return hostnameRegex.MatchString(hostname)
}

// validatePasswordLength prüft die Mindestlänge eines Passworts
func validatePasswordLength(password string, minLength int) bool {
	return len(password) >= minLength
}

// sanitizeFormValue entfernt gefährliche Zeichen aus Formular-Werten
func sanitizeFormValue(value string) string {
	// Entferne Null-Bytes und Control-Characters
	cleaned := strings.Map(func(r rune) rune {
		if r < 32 && r != '\n' && r != '\r' && r != '\t' {
			return -1
		}
		return r
	}, value)
	return strings.TrimSpace(cleaned)
}

// loginResponse ist die Antwort für den Login-Endpunkt
type loginResponse struct {
	Hostname  string            `json:"hostname"`
	HasEfi    bool              `json:"has_efi"`
	HasNvidia bool              `json:"has_nvidia"`
	SBState   string            `json:"sb_state"`
	Running   bool              `json:"running"`
	Environ   map[string]string `json:"environ"`
}

// Login liefert Systeminfos und die aktuelle Konfiguration
func (c *Context) Login(w http.ResponseWriter, _ *http.Request) {
	data := loginResponse{}
	var err error

	// Hostname ermitteln
	data.Hostname, err = os.Hostname()
	if err != nil {
		slog.Error("Hostname konnte nicht ermittelt werden", "error", err)
		http.Error(w, "failed to detect hostname", http.StatusInternalServerError)
		return
	}

	// UEFI-Unterstützung prüfen
	_, err = os.Stat("/sys/firmware/efi")
	if err == nil {
		data.HasEfi = true
	} else if os.IsNotExist(err) {
		data.HasEfi = false
	} else {
		slog.Error("EFI-Status konnte nicht ermittelt werden", "error", err)
		http.Error(w, "failed to detect efi", http.StatusInternalServerError)
		return
	}

	// NVIDIA-Grafikkarte erkennen
	data.HasNvidia = detectNvidia()

	// SecureBoot-Status prüfen
	// Hinweis: mokutil ist nicht überall verfügbar (z.B. in Containern)
	// In diesem Fall wird "Nicht verfügbar" zurückgegeben
	sbState, err := RunAndGetOutput("mokutil", "--sb-state")
	if err != nil {
		slog.Warn("SecureBoot-Status konnte nicht ermittelt werden (mokutil nicht verfügbar)", "error", err)
		data.SBState = "Nicht verfügbar"
	} else {
		data.SBState = string(sbState)
	}

	// Aktueller Status (thread-sicher)
	data.Running = c.IsRunning()
	data.Environ = c.GetAllParameters()

	// Antwort senden
	err = WriteJSON(w, data)
	if err != nil {
		slog.Error("Fehler beim Senden der Daten", "error", err)
		http.Error(w, "failed to write data", http.StatusInternalServerError)
	}
}

// detectNvidia prüft ob eine NVIDIA-Grafikkarte vorhanden ist
func detectNvidia() bool {
	out, err := RunAndGetOutput("nvidia-detect")
	if err != nil {
		slog.Warn("nvidia-detect fehlgeschlagen, nehme keine NVIDIA an", "error", err)
		return false
	}
	outString := string(out)
	if strings.Contains(outString, "No NVIDIA GPU detected") {
		return false
	}
	if strings.Contains(outString, "nvidia-driver") {
		return true
	}
	return false
}

// GetBlockDevices liefert eine Liste aller verfügbaren Festplatten
func (c *Context) GetBlockDevices(w http.ResponseWriter, _ *http.Request) {
	out, err := RunAndGetOutput("lsblk", "-OJ")
	if err != nil {
		slog.Error("lsblk fehlgeschlagen", "error", err)
		http.Error(w, "failed to execute lsblk", http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_, err = w.Write(out)
	if err != nil {
		slog.Error("Fehler beim Senden der Ausgabe", "error", err)
	}
}

// Install startet die Installation mit den übergebenen Parametern
func (c *Context) Install(w http.ResponseWriter, r *http.Request) {
	// Thread-sichere Prüfung ob bereits eine Installation läuft
	if c.IsRunning() {
		slog.Error("Installation läuft bereits")
		http.Error(w, "already running", http.StatusConflict)
		return
	}

	// Formulardaten parsen
	var err error
	contentType := r.Header.Get("Content-Type")
	switch {
	case strings.HasPrefix(contentType, "application/x-www-form-urlencoded"):
		err = r.ParseForm()
	case strings.HasPrefix(contentType, "multipart/form-data"):
		err = r.ParseMultipartForm(1024 * 1024)
	default:
		slog.Error("Unbekannter Content-Type", "content_type", contentType)
		http.Error(w, "failed to parse form", http.StatusBadRequest)
		return
	}
	if err != nil {
		slog.Error("Formular konnte nicht geparst werden", "error", err)
		http.Error(w, "failed to parse form", http.StatusBadRequest)
		return
	}

	// ============================================================================
	// DSGVO-ZUSTIMMUNG VALIDIEREN (KRITISCH!)
	// ============================================================================
	// FÜR SCHÜLER: Warum prüfen wir das im Backend?
	// Die Zustimmung wird zwar im Frontend (Browser) angezeigt, aber ein
	// Angreifer könnte die Frontend-Prüfung umgehen. Deshalb prüfen wir
	// IMMER auch im Backend, ob die Zustimmung erteilt wurde.
	// ============================================================================
	dsgvoAccepted := r.FormValue("ACCEPT_DSGVO")
	if dsgvoAccepted != "true" {
		slog.Error("DSGVO-Zustimmung fehlt oder ungültig", "value", dsgvoAccepted)
		http.Error(w, "Datenschutz-Zustimmung erforderlich. Bitte akzeptieren Sie die Datenschutzhinweise.", http.StatusBadRequest)
		return
	}
	slog.Info("DSGVO-Zustimmung erteilt")

	// Audit-Log: DSGVO-Zustimmung
	_ = c.WriteAuditLog("DSGVO_ACCEPTED", map[string]string{
		"ip": r.RemoteAddr,
	}, true)

	// Parameter validieren und übernehmen
	slog.Debug("Install-Button gedrückt")
	for k, v := range r.Form {
		if len(v) == 0 {
			continue
		}

		// SICHERHEIT: Nur erlaubte Parameter akzeptieren (Whitelist)
		if !allowedEnvVars[k] {
			slog.Warn("Unbekannter Parameter ignoriert (nicht in Whitelist)", "key", k)
			continue
		}

		// Wert bereinigen
		value := sanitizeFormValue(v[0])

		// Spezifische Validierung für kritische Parameter
		switch k {
		case "DISK", "TARGET_DISK":
			if !validateDevicePath(value) {
				slog.Error("Ungültiger Geräte-Pfad", "key", k, "value", value)
				http.Error(w, "Ungültiger Geräte-Pfad: "+k, http.StatusBadRequest)
				return
			}
		case "USERNAME", "USER_NAME":
			if !validateUsername(value) {
				slog.Error("Ungültiger Benutzername", "key", k, "value", value)
				http.Error(w, "Ungültiger Benutzername", http.StatusBadRequest)
				return
			}
		case "HOSTNAME", "HOST_NAME":
			if !validateHostname(value) {
				slog.Error("Ungültiger Hostname", "key", k, "value", value)
				http.Error(w, "Ungültiger Hostname", http.StatusBadRequest)
				return
			}
		case "LUKS_PASSWORD":
			// LUKS-Verschlüsselung: Mindestens 12 Zeichen für Sicherheit
			if !validatePasswordLength(value, 12) {
				slog.Error("LUKS-Passwort zu kurz", "key", k)
				http.Error(w, "LUKS-Passwort muss mindestens 12 Zeichen haben (Empfehlung für Verschlüsselung)", http.StatusBadRequest)
				return
			}
		case "ROOT_PASSWORD", "USER_PASSWORD":
			// Benutzer-Passwörter: Mindestens 8 Zeichen
			if !validatePasswordLength(value, 8) {
				slog.Error("Passwort zu kurz", "key", k)
				http.Error(w, "Passwort muss mindestens 8 Zeichen haben", http.StatusBadRequest)
				return
			}
			// Passwort nicht in Debug-Logs ausgeben
			slog.Debug("Formular-Wert", "key", k, "value", "[REDACTED]")
			c.SetParameter(k, value)
			continue
		}

		slog.Debug("Formular-Wert", "key", k, "value", value)
		c.SetParameter(k, value)
	}

	// Audit-Log: Installation gestartet
	disk, _ := c.GetParameter("DISK")
	username, _ := c.GetParameter("USERNAME")
	_ = c.WriteAuditLog("INSTALL_START", map[string]string{
		"disk":     disk,
		"username": username,
		"ip":       r.RemoteAddr,
	}, true)

	// Installation starten
	c.DoRunInstall()
}

// processStatus ist die Antwort für den ProcessStatus-Endpunkt
type processStatus struct {
	Status     string `json:"status"`
	Output     string `json:"output"`
	ReturnCode int    `json:"return_code"`
	Command    string `json:"command"`
}

// ProcessStatus liefert den Status der laufenden Installation
func (c *Context) ProcessStatus(w http.ResponseWriter, _ *http.Request) {
	// Thread-sichere Zugriffe
	c.mu.RLock()
	cmd := c.RunningCmd
	output := c.CmdOutput.String()
	c.mu.RUnlock()

	s := processStatus{
		Status:     "RUNNING",
		Output:     output,
		ReturnCode: -1,
		Command:    "",
	}

	if cmd == nil || cmd.Process == nil {
		http.Error(w, "no running process", http.StatusNotFound)
		return
	}

	if cmd.ProcessState != nil {
		s.Status = "FINISHED"
		s.ReturnCode = cmd.ProcessState.ExitCode()
		s.Command = strings.Join(cmd.Args, " ")
	}

	err := WriteJSON(w, s)
	if err != nil {
		slog.Error("Fehler beim Senden der Daten", "error", err)
		http.Error(w, "failed to write data", http.StatusInternalServerError)
	}
}

// DownloadLog liefert die komplette Installations-Ausgabe als Download
func (c *Context) DownloadLog(w http.ResponseWriter, _ *http.Request) {
	w.Header().Add("Content-Type", "text/plain;charset=UTF-8")
	w.Header().Add("Content-Disposition", "attachment;filename=installer.log")

	// Thread-sicherer Zugriff auf CmdOutput
	c.mu.RLock()
	logData := c.CmdOutput.Bytes()
	c.mu.RUnlock()

	_, err := w.Write(logData)
	if err != nil {
		slog.Error("Fehler beim Senden der Daten", "error", err)
	}
}

// Clear stoppt die laufende Installation und löscht die Ausgabe
func (c *Context) Clear(w http.ResponseWriter, r *http.Request) {
	cmd := c.GetRunningCmd()

	if cmd == nil || cmd.Process == nil {
		return
	}

	if cmd.ProcessState != nil {
		// Bereits beendet - aufräumen (thread-sicher)
		c.ClearRunningCmd()

		// Audit-Log: Installation beendet
		_ = c.WriteAuditLog("INSTALL_FINISHED", map[string]string{
			"exit_code": strconv.Itoa(cmd.ProcessState.ExitCode()),
			"ip":        r.RemoteAddr,
		}, cmd.ProcessState.ExitCode() == 0)
		return
	}

	// Audit-Log: Installation abgebrochen
	_ = c.WriteAuditLog("INSTALL_CANCELLED", map[string]string{
		"ip": r.RemoteAddr,
	}, false)

	err := cmd.Cancel()
	if err != nil {
		slog.Error("Prozess konnte nicht gestoppt werden", "error", err)
		http.Error(w, "failed to stop the process", http.StatusInternalServerError)
	}
}
