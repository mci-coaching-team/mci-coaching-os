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
	"encoding/json"
	"net/http"
	"os/exec"
)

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
func RunAndGetOutput(command ...string) ([]byte, error) {
	path, err := exec.LookPath(command[0])
	if err != nil {
		return nil, err
	}
	out, err := exec.Command(path, command[1:]...).Output()
	if err != nil {
		return nil, err
	}
	return out, nil
}
