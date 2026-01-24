// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - API Hilfsfunktionen
============================================================================
Diese Datei enthält Hilfsfunktionen für die HTTP-Handler.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
============================================================================
*/

import (
	"context"
	"encoding/json"
	"net/http"
	"os/exec"
	"time"
)

// DefaultCommandTimeout ist der Standard-Timeout für Shell-Befehle
// FÜR SCHÜLER: Wenn ein Befehl nach 30 Sekunden nicht fertig ist,
// wird er automatisch abgebrochen. Das verhindert, dass das System
// bei einem hängenden Befehl blockiert.
const DefaultCommandTimeout = 30 * time.Second

// WriteJSON schreibt Daten als JSON in die HTTP-Response
func WriteJSON(w http.ResponseWriter, data any) error {
	jData, err := json.Marshal(data)
	if err != nil {
		return err
	}
	w.Header().Set("Content-Type", "application/json")
	_, err = w.Write(jData)
	return err
}

// RunAndGetOutput führt einen Befehl aus und gibt die Standardausgabe zurück
// Der Befehl wird nach DefaultCommandTimeout (30s) automatisch abgebrochen.
func RunAndGetOutput(command ...string) ([]byte, error) {
	return RunAndGetOutputWithTimeout(DefaultCommandTimeout, command...)
}

// RunAndGetOutputWithTimeout führt einen Befehl mit benutzerdefiniertem Timeout aus
// FÜR SCHÜLER: Der Context wird verwendet, um den Befehl nach einer
// bestimmten Zeit automatisch abzubrechen. So kann ein hängender Befehl
// (z.B. wenn ein Gerät nicht antwortet) das System nicht blockieren.
func RunAndGetOutputWithTimeout(timeout time.Duration, command ...string) ([]byte, error) {
	path, err := exec.LookPath(command[0])
	if err != nil {
		return nil, err
	}

	// Context mit Timeout erstellen
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()

	// Befehl mit Context ausführen
	out, err := exec.CommandContext(ctx, path, command[1:]...).Output()
	if err != nil {
		// Prüfen ob es ein Timeout-Fehler war
		if ctx.Err() == context.DeadlineExceeded {
			return nil, context.DeadlineExceeded
		}
		return nil, err
	}
	return out, nil
}
