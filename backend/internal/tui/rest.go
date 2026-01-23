// Package tui enthält die Terminal-Benutzeroberfläche.
package tui

/*
============================================================================
MCI COACHING OS - REST-API Client für TUI
============================================================================
Diese Datei enthält Funktionen für die Kommunikation zwischen TUI und Backend.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was ist eine REST-API?
============================================================================
REST ist ein Architekturstil für Webdienste. Die TUI kommuniziert mit
dem Backend über HTTP-Anfragen:

- GET /login        → Hole Systeminfos und Einstellungen
- GET /block_devices → Hole Liste verfügbarer Festplatten
- POST /install     → Starte die Installation
- GET /clear        → Stoppe die Installation
- WS /process_output → WebSocket für Live-Ausgabe
============================================================================
*/

import (
	"fmt"
	"io"
	"net/http"
	"net/url"

	"golang.org/x/net/websocket"

	"github.com/r0b0/debian-installer/backend/internal/model"
)

// LoginToBackend holt die Konfiguration und Systeminfos vom Backend
func LoginToBackend(baseUrl *url.URL) (model.Config, error) {
	client := http.Client{}
	resp, err := client.Get(baseUrl.JoinPath("login").String())
	if err != nil {
		return model.Config{}, err
	}
	defer resp.Body.Close()
	return model.ParseLoginJSON(resp.Body)
}

// GetAvailableDrives holt die Liste der verfügbaren Festplatten
func GetAvailableDrives(baseUrl *url.URL) ([]string, []string, error) {
	client := http.Client{}
	resp, err := client.Get(baseUrl.JoinPath("block_devices").String())
	if err != nil {
		return []string{}, []string{}, err
	}
	defer resp.Body.Close()

	devices, err := model.ParseLsblkJSON(resp.Body)
	if err != nil {
		return []string{}, []string{}, err
	}

	var drives []string
	var driveDescriptions []string

	for _, device := range devices.Blockdevices {
		drives = append(drives, device.Path)
		driveDescription := fmt.Sprintf("%s %s (%s)", device.Path, device.Model, device.Size)
		driveDescriptions = append(driveDescriptions, driveDescription)
	}

	return drives, driveDescriptions, nil
}

// ProcessOutput startet einen WebSocket zur Anzeige der Installer-Ausgabe
func ProcessOutput(baseUrl *url.URL, log io.Writer) {
	origin := "http://localhost/"
	wsUrl := baseUrl.JoinPath("process_output")
	wsUrl.Scheme = "ws"

	ws, err := websocket.Dial(wsUrl.String(), "", origin)
	if err != nil {
		Log(log, "Fehler bei WebSocket-Verbindung: %v", err)
		return
	}

	// Goroutine: Läuft im Hintergrund und leitet Ausgabe weiter
	go func() {
		_, err := io.Copy(log, ws)
		if err != nil {
			Log(log, "Fehler beim Lesen des WebSocket: %v", err)
		}
		Log(log, "Installation beendet")
	}()
}

// StartInstallation sendet alle Einstellungen an das Backend
func StartInstallation(m *model.Config, baseUrl *url.URL, log io.Writer) error {
	post := url.Values{}

	// Zielgerät
	post.Set("DISK", m.Disk)
	post.Set("DEBIAN_VERSION", m.DebianVersion)

	// Benutzereinstellungen
	post.Set("USERNAME", m.Username)
	post.Set("USER_FULL_NAME", m.UserFullName)
	post.Set("USER_PASSWORD", m.UserPassword)
	post.Set("ROOT_PASSWORD", m.RootPassword)

	// Verschlüsselung
	post.Set("DISABLE_LUKS", m.DisableLuks)
	post.Set("LUKS_PASSWORD", m.LuksPassword)
	post.Set("ENABLE_TPM", m.EnableTpm)

	// SecureBoot
	post.Set("ENABLE_MOK_SIGNED_UKI", m.EnableMokUki)
	post.Set("MOK_ENROLL_PASSWORD", m.MokPassword)

	// Systemkonfiguration
	post.Set("HOSTNAME", m.Hostname)
	post.Set("TIMEZONE", m.Timezone)
	post.Set("SWAP_SIZE", m.SwapSize)

	// Software
	post.Set("NVIDIA_PACKAGE", m.NvidiaPackage)
	post.Set("ENABLE_FLATHUB", m.EnableFlathub)
	post.Set("ENABLE_POPCON", m.EnablePopcon)

	// MCI Coaching OS spezifisch
	post.Set("SCHOOL_NAME", m.SchoolName)
	post.Set("ENABLE_LEARNING_UNITS", m.EnableLearningUnits)
	post.Set("LOCALE", m.Locale)

	// Anfrage senden
	client := http.Client{}
	resp, err := client.PostForm(baseUrl.JoinPath("install").String(), post)
	if err != nil {
		Log(log, "Fehler beim Senden der Formulardaten: %v", err)
		return err
	}
	defer resp.Body.Close()

	Log(log, "Installation gestartet: %s", resp.Status)
	return nil
}

// Stop bricht die laufende Installation ab
func Stop(baseUrl *url.URL) error {
	client := http.Client{}
	resp, err := client.Get(baseUrl.JoinPath("clear").String())
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	return nil
}
