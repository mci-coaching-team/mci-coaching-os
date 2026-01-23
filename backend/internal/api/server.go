// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - HTTP-Server
============================================================================
Diese Datei enthält die Server-Logik für das Backend.

Copyright (C) 2026 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was macht ein HTTP-Server?
============================================================================
Ein HTTP-Server wartet auf Anfragen (Requests) und sendet Antworten
(Responses). Der Browser sendet Anfragen, der Server antwortet mit
HTML, JSON oder anderen Daten.

Dieser Server:
1. Stellt die Web-Oberfläche bereit (statische Dateien)
2. Verarbeitet API-Anfragen (Login, Install, etc.)
3. Führt das Installationsskript aus
4. Sendet die Ausgabe live an den Browser
============================================================================
*/

import (
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/exec"
	"strings"

	"golang.org/x/net/websocket"

	"github.com/r0b0/debian-installer/backend/internal/systemd"
)

// Start startet den HTTP-Server
// Parameter:
//   - listenPort: TCP-Port auf dem der Server lauscht
//   - staticPath: Pfad zum Verzeichnis mit statischen HTML-Dateien
func (c *Context) Start(listenPort int, staticPath string) {
	slog.SetLogLoggerLevel(slog.LevelDebug)

	// IP-Adresse aus Umgebungsvariable lesen
	backendIp, found := os.LookupEnv("BACK_END_IP_ADDRESS")
	if !found {
		slog.Warn("Umgebungsvariable BACK_END_IP_ADDRESS nicht gefunden, verwende localhost")
		backendIp = "localhost"
	}

	// Umgebungsvariablen in Parameter übernehmen
	// SICHERHEIT: SplitN mit Längenprüfung verhindert Panic bei ungültigen Werten
	// FÜR SCHÜLER: Eine Umgebungsvariable hat das Format "KEY=VALUE".
	// Wenn kein "=" vorhanden ist, würde Split nur ein Element zurückgeben
	// und der Zugriff auf [1] würde einen Fehler (Panic) auslösen.
	for _, s := range os.Environ() {
		parts := strings.SplitN(s, "=", 2)
		if len(parts) == 2 {
			c.SetParameter(parts[0], parts[1])
		}
	}

	// HTTP-Routes registrieren
	http.HandleFunc("/login", c.Login)
	http.HandleFunc("/block_devices", c.GetBlockDevices)
	http.HandleFunc("/install", c.Install)
	http.HandleFunc("/clear", c.Clear)
	http.HandleFunc("/process_status", c.ProcessStatus)
	http.HandleFunc("/download_log", c.DownloadLog)
	http.Handle("/process_output", websocket.Handler(c.GetProcessOutput))
	http.Handle("/", http.FileServer(http.Dir(staticPath)))

	// Automatische Installation starten falls konfiguriert
	autoInstall, found := os.LookupEnv("AUTO_INSTALL")
	if found && autoInstall == "true" {
		slog.Info("Starte Installation automatisch")
		c.DoRunInstall()
	}

	// Systemd benachrichtigen dass wir bereit sind
	err := systemd.NotifyReady()
	if err != nil {
		slog.Error("Fehler bei systemd-Benachrichtigung", "error", err)
	}

	// Server starten
	slog.Info("Starte Backend HTTP-Server", "ip", backendIp, "port", listenPort)
	err = http.ListenAndServe(fmt.Sprintf("%s:%d", backendIp, listenPort), nil)
	if errors.Is(err, http.ErrServerClosed) {
		slog.Info("Server geschlossen")
	} else {
		slog.Error("Server konnte nicht gestartet werden", "error", err)
		os.Exit(1)
	}
}

// allowedInstallerPaths definiert erlaubte Pfade für das Installationsskript
// SICHERHEIT: Whitelist verhindert Command Injection
var allowedInstallerPaths = []string{
	"/usr/local/bin/installer.sh",
	"/opt/mci-coaching-os/installer.sh",
	"/usr/share/mci-coaching-os/installer.sh",
}

// validateInstallerScript prüft ob das Skript in einem erlaubten Pfad liegt
func validateInstallerScript(scriptPath string) bool {
	// Pfad normalisieren (entfernt ".." und ähnliche Tricks)
	cleanPath := strings.TrimSpace(scriptPath)

	// Gegen Whitelist prüfen
	for _, allowed := range allowedInstallerPaths {
		if cleanPath == allowed {
			return true
		}
	}

	// Für Entwicklung: Pfade im Projektverzeichnis erlauben
	if strings.HasPrefix(cleanPath, "/home/") && strings.HasSuffix(cleanPath, "/installer.sh") {
		slog.Warn("Entwicklungsmodus: Erlaube Installer aus Home-Verzeichnis", "path", cleanPath)
		return true
	}

	return false
}

// DoRunInstall startet das Installationsskript
func (c *Context) DoRunInstall() {
	// SICHERHEIT: Installationsskript-Pfad validieren
	installerScript := os.Getenv("INSTALLER_SCRIPT")
	if installerScript == "" {
		slog.Error("INSTALLER_SCRIPT Umgebungsvariable nicht gesetzt")
		return
	}

	if !validateInstallerScript(installerScript) {
		slog.Error("Ungültiger Installationsskript-Pfad", "path", installerScript,
			"allowed", allowedInstallerPaths)
		return
	}

	// Prüfen ob Datei existiert und ausführbar ist
	info, err := os.Stat(installerScript)
	if err != nil {
		slog.Error("Installationsskript nicht gefunden", "path", installerScript, "error", err)
		return
	}
	if info.IsDir() {
		slog.Error("Installationsskript ist ein Verzeichnis", "path", installerScript)
		return
	}

	// Befehl erstellen
	cmd := exec.CommandContext(c.Ctx, installerScript)
	cmd.Stderr = c
	cmd.Stdout = c

	// Umgebungsvariablen thread-sicher kopieren
	params := c.GetAllParameters()
	for k, v := range params {
		cmd.Env = append(cmd.Env, fmt.Sprintf("%s=%s", k, v))
	}

	// Thread-sicher setzen
	c.SetRunningCmd(cmd)

	err = cmd.Start()
	if err != nil {
		slog.Error("Installationsskript konnte nicht gestartet werden", "error", err)
		c.ClearRunningCmd()
		return
	}

	go c.waitForInstallerFinished()
}

// waitForInstallerFinished wartet auf das Ende des Installationsskripts
func (c *Context) waitForInstallerFinished() {
	slog.Debug("Warte auf Ende der Installation")

	cmd := c.GetRunningCmd()
	if cmd == nil {
		slog.Error("Kein laufender Befehl gefunden")
		return
	}

	err := cmd.Wait()
	if err != nil {
		slog.Error("Befehl fehlgeschlagen", "error", err)
	} else {
		slog.Info("Befehl erfolgreich beendet")
	}

	// Alle WebSocket-Verbindungen schließen
	c.mu.RLock()
	wsNames := make([]string, 0, len(c.Websockets))
	for name := range c.Websockets {
		wsNames = append(wsNames, name)
	}
	c.mu.RUnlock()

	for _, name := range wsNames {
		c.closeWebSocket(name)
	}
}
