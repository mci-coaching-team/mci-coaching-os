// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - WebSocket-Handler
============================================================================
Diese Datei implementiert die WebSocket-Verbindungen für die Live-Ausgabe
des Installationsprozesses.

Copyright (C) 2026 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was sind WebSockets?
============================================================================
WebSockets ermöglichen bidirektionale Echtzeitkommunikation zwischen
Browser und Server. Anders als normale HTTP-Anfragen bleibt die Verbindung
offen und beide Seiten können jederzeit Daten senden.

Verwendung hier:
- Server sendet Installation-Logs an Browser
- Browser zeigt Logs in Echtzeit an
============================================================================
*/

import (
	"log/slog"

	"github.com/google/uuid"
	"golang.org/x/net/websocket"
)

// GetProcessOutput ist der WebSocket-Handler für die Installer-Ausgabe
func (c *Context) GetProcessOutput(ws *websocket.Conn) {
	slog.Debug("Neue WebSocket-Verbindung", "addr", ws.RemoteAddr().String())

	// Bestehende Ausgabe an neuen Client senden (thread-sicher)
	c.mu.RLock()
	existingOutput := c.CmdOutput.Bytes()
	c.mu.RUnlock()

	_, err := ws.Write(existingOutput)
	if err != nil {
		slog.Warn("Fehler beim Senden des bestehenden Buffers", "error", err)
		return
	}

	// WebSocket registrieren und auf Schließung warten
	done := c.addWebsocket(ws)
	name := <-done
	slog.Debug("WebSocket-Verbindung geschlossen", "name", name)
}

// addWebsocket registriert eine neue WebSocket-Verbindung (thread-sicher)
func (c *Context) addWebsocket(ws *websocket.Conn) chan string {
	c.mu.Lock()
	defer c.mu.Unlock()

	name := uuid.New().String()
	c.Websockets[name] = ws
	n := make(chan string)
	c.WsHandlers[name] = n
	return n
}

// Write implementiert io.Writer und sendet Daten an alle verbundenen Clients
// SICHERHEIT: Thread-sicher durch Mutex
func (c *Context) Write(p []byte) (int, error) {
	c.mu.Lock()
	// In lokalen Buffer schreiben
	c.CmdOutput.Write(p)

	// Kopie der WebSockets für thread-sicheres Iterieren
	websocketsCopy := make(map[string]*websocket.Conn, len(c.Websockets))
	for k, v := range c.Websockets {
		websocketsCopy[k] = v
	}
	c.mu.Unlock()

	// An alle WebSocket-Clients senden (ohne Lock)
	slog.Debug("Sende Nachricht an alle WebSockets", "bytes", len(p))
	var toClose []string
	for name, ws := range websocketsCopy {
		_, err := ws.Write(p)
		if err != nil {
			slog.Warn("Fehler beim Schreiben an WebSocket, markiere zum Schließen",
				"socket", name, "error", err)
			toClose = append(toClose, name)
		}
	}

	// Fehlerhafte Verbindungen schließen
	for _, name := range toClose {
		c.closeWebSocket(name)
	}

	return len(p), nil
}

// closeWebSocket schließt eine WebSocket-Verbindung und entfernt sie (thread-sicher)
func (c *Context) closeWebSocket(name string) {
	c.mu.Lock()
	done, exists := c.WsHandlers[name]
	if !exists {
		c.mu.Unlock()
		return
	}
	delete(c.Websockets, name)
	delete(c.WsHandlers, name)
	c.mu.Unlock()

	// Signal außerhalb des Locks senden, um Deadlock zu vermeiden
	select {
	case done <- name:
	default:
		// Channel bereits geschlossen oder voll
	}
}
