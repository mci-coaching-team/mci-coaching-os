// Package model enthält die Datenstrukturen für die Installer-Konfiguration.
package model

/*
============================================================================
MCI COACHING OS - Datenmodell
============================================================================
Diese Datei definiert die Datenstruktur für die Installer-Konfiguration.
Sie wird vom Backend verwendet, um Einstellungen zwischen UI und Script
auszutauschen.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
Siehe <https://www.gnu.org/licenses/> für Details.

============================================================================
FÜR SCHÜLER: Was ist ein Datenmodell?
============================================================================
Ein Datenmodell ist eine Beschreibung der Daten, die ein Programm verwendet.

In Go verwenden wir "struct" (Struktur), um zusammengehörige Daten zu
gruppieren. Hier speichern wir alle Einstellungen für die Installation:
- Welche Festplatte soll verwendet werden?
- Welcher Benutzername?
- Welches Passwort?

Die JSON-Tags (z.B. `json:"DISK"`) definieren, wie die Daten beim
Speichern/Laden benannt werden.
============================================================================
*/

import (
	_ "embed"
	"encoding/json"
	"io"
	"strings"
)

// ============================================================================
// HAUPTMODELL - Alle Installer-Einstellungen
// ============================================================================

// Config enthält alle Konfigurationsoptionen für die Installation.
// WICHTIG: Wenn hier neue Felder hinzugefügt werden, müssen sie auch in
// StartInstallation() im tui-Paket hinzugefügt werden!
type Config struct {
	// Zielgerät für die Installation (z.B. "/dev/sda")
	Disk string `json:"DISK"`

	// Debian-Version (z.B. "testing")
	DebianVersion string `json:"DEBIAN_VERSION"`

	// Benutzereinstellungen
	Username     string `json:"USERNAME"`       // Login-Name (z.B. "schueler")
	UserFullName string `json:"USER_FULL_NAME"` // Vollständiger Name
	UserPassword string `json:"USER_PASSWORD"`  // Benutzer-Passwort
	RootPassword string `json:"ROOT_PASSWORD"`  // Administrator-Passwort

	// Verschlüsselungseinstellungen
	DisableLuks  string `json:"DISABLE_LUKS"`  // "true" deaktiviert Verschlüsselung
	LuksPassword string `json:"LUKS_PASSWORD"` // Passwort für Festplattenverschlüsselung
	EnableTpm    string `json:"ENABLE_TPM"`    // "true" aktiviert TPM-Entsperrung

	// SecureBoot-Einstellungen
	EnableMokUki string `json:"ENABLE_MOK_SIGNED_UKI"` // "true" aktiviert MOK-Signierung
	MokPassword  string `json:"MOK_ENROLL_PASSWORD"`   // Passwort für MOK-Registrierung

	// Systemkonfiguration
	Hostname string `json:"HOSTNAME"`  // Computername
	Timezone string `json:"TIMEZONE"`  // Zeitzone (z.B. "Europe/Berlin")
	SwapSize string `json:"SWAP_SIZE"` // Auslagerungsspeicher in GB

	// Software-Optionen
	NvidiaPackage string `json:"NVIDIA_PACKAGE"` // NVIDIA-Treiber (z.B. "nvidia-driver")
	EnablePopcon  string `json:"ENABLE_POPCON"`  // Debian-Umfrage (DSGVO-relevant!)
	EnableFlathub string `json:"ENABLE_FLATHUB"` // Flatpak App-Store

	// MCI Coaching OS - Bildungseinstellungen
	SchoolName          string `json:"SCHOOL_NAME"`           // Name der Schule (optional)
	EnableLearningUnits string `json:"ENABLE_LEARNING_UNITS"` // Lerneinheiten installieren

	// DSGVO-Konformität
	Locale string `json:"LOCALE"` // Spracheinstellung (z.B. "de_DE.UTF-8")
}

// ============================================================================
// LOGIN-ANTWORT
// ============================================================================

// LoginResponse enthält die Daten, die beim Start vom Backend geladen werden.
type LoginResponse struct {
	Environ  Config `json:"environ"`  // Voreinstellungen aus installer.ini
	HasEfi   bool   `json:"has_efi"`  // Unterstützt der PC UEFI?
	Hostname string `json:"hostname"` // Aktueller Computername
	Running  bool   `json:"running"`  // Läuft bereits eine Installation?
}

// ParseLoginJSON liest die Login-Antwort aus JSON
func ParseLoginJSON(data io.Reader) (Config, error) {
	var login LoginResponse
	err := json.NewDecoder(data).Decode(&login)
	if err != nil {
		return Config{}, err
	}
	return login.Environ, nil
}

// ============================================================================
// BLOCKGERÄTE - Verfügbare Festplatten
// ============================================================================

// BlockDevice repräsentiert eine Festplatte oder SSD
type BlockDevice struct {
	Path  string `json:"path"`  // Gerätepfad (z.B. "/dev/sda")
	Model string `json:"Model"` // Herstellerbezeichnung
	Size  string `json:"size"`  // Größe (z.B. "500G")
}

// LsblkResponse ist die Antwort von "lsblk" mit allen Blockgeräten
type LsblkResponse struct {
	Blockdevices []BlockDevice `json:"blockdevices"`
}

// ParseLsblkJSON liest die lsblk-Antwort aus JSON
func ParseLsblkJSON(data io.Reader) (LsblkResponse, error) {
	var devices LsblkResponse
	err := json.NewDecoder(data).Decode(&devices)
	if err != nil {
		return LsblkResponse{}, err
	}
	return devices, nil
}

// ============================================================================
// ZEITZONEN-DATEN
// ============================================================================

//go:embed timezones.txt
var timezonesStr string

// Timezones enthält alle verfügbaren Zeitzonen
var Timezones = strings.Split(timezonesStr, "\n")

// GetTimeZoneIndex findet den Index einer Zeitzone in der Liste
func GetTimeZoneIndex(tz string) int {
	return GetSliceIndex(tz, Timezones)
}

// GetSliceIndex findet den Index eines Elements in einem Slice
func GetSliceIndex(what string, where []string) int {
	for i, t := range where {
		if what == t {
			return i
		}
	}
	return 0
}
