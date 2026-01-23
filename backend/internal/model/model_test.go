// Package model enthält die Datenstrukturen für die Installer-Konfiguration.
package model

/*
============================================================================
MCI COACHING OS - Datenmodell Tests
============================================================================
Diese Datei enthält Tests für die Datenmodell-Funktionen.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was sind Unit-Tests?
============================================================================
Unit-Tests prüfen einzelne Funktionen (Units) auf korrektes Verhalten.

Vorteile von Tests:
  - Fehler werden früh erkannt
  - Änderungen können sicher durchgeführt werden
  - Code-Verhalten wird dokumentiert

In Go werden Tests mit "go test" ausgeführt.
============================================================================
*/

import (
	"os"
	"testing"
)

// TestParseLsblkJSON prüft das Parsen von lsblk-Ausgaben
func TestParseLsblkJSON(t *testing.T) {
	f, err := os.Open("../../test_data/lsblk.json")
	if err != nil {
		t.Fatalf("Konnte JSON-Datei nicht öffnen: %v", err)
	}
	defer f.Close()

	devices, err := ParseLsblkJSON(f)
	if err != nil {
		t.Fatalf("Konnte JSON nicht parsen: %v", err)
	}
	if len(devices.Blockdevices) == 0 {
		t.Fatalf("Keine Geräte geparst: %v", devices.Blockdevices)
	}

	device := devices.Blockdevices[0]
	t.Logf("Erstes Gerät: %v", device)
	if "/dev/sda" != device.Path {
		t.Errorf("Erster Gerätepfad = %s; erwartet /dev/sda", device.Path)
	}
}

// TestParseLoginJSON prüft das Parsen von Login-Antworten
func TestParseLoginJSON(t *testing.T) {
	f, err := os.Open("../../test_data/login.json")
	if err != nil {
		t.Fatalf("Konnte JSON-Datei nicht öffnen: %v", err)
	}
	defer f.Close()

	_, err = ParseLoginJSON(f)
	if err != nil {
		t.Fatalf("Konnte JSON nicht parsen: %v", err)
	}
}

// TestGetTimeZoneIndex prüft das Finden von Zeitzonen
func TestGetTimeZoneIndex(t *testing.T) {
	// UTC sollte in der Liste sein
	const expectedOffset = 589 // Position von UTC in der Zeitzonenliste
	offset := GetTimeZoneIndex("UTC")
	if expectedOffset != offset {
		t.Errorf("UTC-Zeitzonenindex = %d; erwartet %d", offset, expectedOffset)
	}
}

// TestGetSliceIndex prüft das Finden von Elementen in Slices
func TestGetSliceIndex(t *testing.T) {
	testSlice := []string{"a", "b", "c"}
	const searchFor = "b"
	index := GetSliceIndex(searchFor, testSlice)
	if 1 != index {
		t.Errorf("Slice-Index = %d; erwartet 1", index)
	}
}

// TestGetSliceIndexNotFound prüft das Verhalten bei nicht gefundenen Elementen
func TestGetSliceIndexNotFound(t *testing.T) {
	testSlice := []string{"a", "b", "c"}
	index := GetSliceIndex("x", testSlice)
	if 0 != index {
		t.Errorf("Slice-Index für 'x' = %d; erwartet 0 (Standard)", index)
	}
}
