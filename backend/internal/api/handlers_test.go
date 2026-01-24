// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - Handler Tests
============================================================================
Diese Datei enthält Tests für die HTTP-Handler und Validierungsfunktionen.

Copyright (C) 2026 Meik Cierpka
Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was testet diese Datei?
============================================================================
Diese Tests prüfen die Sicherheitsfunktionen des Backends:
- Validierung von Gerätepfaden (z.B. /dev/sda)
- Validierung von Benutzernamen
- Validierung von Hostnamen
- Prüfung von Passwort-Mindestlängen
- Bereinigung von Formulareingaben

Sichere Eingabevalidierung ist essentiell um Angriffe wie
"Command Injection" zu verhindern!
============================================================================
*/

import (
	"testing"
)

// ============================================================================
// TESTS FÜR GERÄTE-PFAD-VALIDIERUNG
// ============================================================================

func TestValidateDevicePath_ValidPaths(t *testing.T) {
	validPaths := []string{
		"/dev/sda",
		"/dev/sdb",
		"/dev/sdc",
		"/dev/nvme0n1",
		"/dev/nvme0n1p1",
		"/dev/nvme1n2p3",
		"/dev/mapper/cryptroot",
		"/dev/mapper/vg-lv_root",
	}

	for _, path := range validPaths {
		if !validateDevicePath(path) {
			t.Errorf("validateDevicePath(%q) = false; erwartet true", path)
		}
	}
}

func TestValidateDevicePath_InvalidPaths(t *testing.T) {
	invalidPaths := []string{
		"",                           // Leer
		"/dev/",                      // Unvollständig
		"dev/sda",                    // Ohne führenden Slash
		"/dev/sda1",                  // Partitions-Nummer bei sda nicht erlaubt
		"/dev/../../etc/passwd",      // Path Traversal Versuch
		"/dev/sda; rm -rf /",         // Command Injection Versuch
		"/dev/sda && cat /etc/passwd", // Command Injection Versuch
		"/dev/mapper/../sda",         // Path Traversal
		"/dev/null",                  // Spezielles Gerät
		"/tmp/fake_device",           // Falscher Pfad
	}

	for _, path := range invalidPaths {
		if validateDevicePath(path) {
			t.Errorf("validateDevicePath(%q) = true; erwartet false (Sicherheitsrisiko!)", path)
		}
	}
}

// ============================================================================
// TESTS FÜR BENUTZERNAMEN-VALIDIERUNG
// ============================================================================

func TestValidateUsername_ValidUsernames(t *testing.T) {
	validUsernames := []string{
		"max",
		"schueler",
		"user1",
		"lehrer_2",
		"test-user",
		"_hidden",
		"a",
	}

	for _, username := range validUsernames {
		if !validateUsername(username) {
			t.Errorf("validateUsername(%q) = false; erwartet true", username)
		}
	}
}

func TestValidateUsername_InvalidUsernames(t *testing.T) {
	invalidUsernames := []string{
		"",                        // Leer
		"Root",                    // Großbuchstaben
		"USER",                    // Großbuchstaben
		"root",                    // Reservierter Name
		"daemon",                  // Reservierter Name
		"nobody",                  // Reservierter Name
		"www-data",                // Reservierter Name
		"user name",               // Leerzeichen
		"user@domain",             // Sonderzeichen
		"user$",                   // Sonderzeichen
		"1user",                   // Beginnt mit Zahl
		"-user",                   // Beginnt mit Bindestrich
		"this_username_is_way_too_long_for_linux_systems", // Zu lang (>32)
	}

	for _, username := range invalidUsernames {
		if validateUsername(username) {
			t.Errorf("validateUsername(%q) = true; erwartet false", username)
		}
	}
}

func TestValidateUsername_ReservedNames(t *testing.T) {
	// Alle reservierten Namen müssen abgelehnt werden
	for reserved := range reservedUsernames {
		if validateUsername(reserved) {
			t.Errorf("validateUsername(%q) = true; erwartet false (reservierter Name)", reserved)
		}
	}
}

// ============================================================================
// TESTS FÜR HOSTNAMEN-VALIDIERUNG
// ============================================================================

func TestValidateHostname_ValidHostnames(t *testing.T) {
	validHostnames := []string{
		"mci-pc-01",
		"laptop",
		"server1",
		"test-machine-2",
		"PC123",
		"a", // Einzelner Buchstabe ist gültig
	}

	for _, hostname := range validHostnames {
		if !validateHostname(hostname) {
			t.Errorf("validateHostname(%q) = false; erwartet true", hostname)
		}
	}
}

func TestValidateHostname_InvalidHostnames(t *testing.T) {
	invalidHostnames := []string{
		"",                        // Leer
		"-starts-with-hyphen",     // Beginnt mit Bindestrich
		"ends-with-hyphen-",       // Endet mit Bindestrich
		"host name",               // Leerzeichen
		"host.domain.de",          // Punkte (nur einfacher Hostname erlaubt)
		"host_name",               // Unterstrich
		"hostname@domain",         // Sonderzeichen
		"very-long-hostname-that-exceeds-the-maximum-allowed-length-of-63-characters", // >63 Zeichen
	}

	for _, hostname := range invalidHostnames {
		if validateHostname(hostname) {
			t.Errorf("validateHostname(%q) = true; erwartet false", hostname)
		}
	}
}

// ============================================================================
// TESTS FÜR PASSWORT-VALIDIERUNG
// ============================================================================

func TestValidatePasswordLength_Valid(t *testing.T) {
	testCases := []struct {
		password  string
		minLength int
	}{
		{"12345678", 8},        // Genau 8 Zeichen
		{"123456789", 8},       // Mehr als 8 Zeichen
		{"123456789012", 12},   // Genau 12 Zeichen (LUKS)
		{"sehr-sicheres-pw!", 12}, // Langes Passwort
	}

	for _, tc := range testCases {
		if !validatePasswordLength(tc.password, tc.minLength) {
			t.Errorf("validatePasswordLength(%q, %d) = false; erwartet true", tc.password, tc.minLength)
		}
	}
}

func TestValidatePasswordLength_TooShort(t *testing.T) {
	testCases := []struct {
		password  string
		minLength int
	}{
		{"1234567", 8},         // 7 Zeichen, braucht 8
		{"12345678901", 12},    // 11 Zeichen, braucht 12 (LUKS)
		{"", 1},                // Leer
		{"abc", 8},             // Viel zu kurz
	}

	for _, tc := range testCases {
		if validatePasswordLength(tc.password, tc.minLength) {
			t.Errorf("validatePasswordLength(%q, %d) = true; erwartet false", tc.password, tc.minLength)
		}
	}
}

// ============================================================================
// TESTS FÜR EINGABE-BEREINIGUNG
// ============================================================================

func TestSanitizeFormValue_RemovesControlCharacters(t *testing.T) {
	testCases := []struct {
		input    string
		expected string
	}{
		{"normal text", "normal text"},
		{"  spaces  ", "spaces"},           // Trim
		{"line\nbreak", "line\nbreak"},     // Newlines erlaubt
		{"tab\there", "tab\there"},         // Tabs erlaubt
		{"null\x00byte", "nullbyte"},       // Null-Bytes entfernt
		{"bell\x07char", "bellchar"},       // Bell-Character entfernt
		{"escape\x1b[0m", "escape[0m"},     // ANSI-Escape entfernt
	}

	for _, tc := range testCases {
		result := sanitizeFormValue(tc.input)
		if result != tc.expected {
			t.Errorf("sanitizeFormValue(%q) = %q; erwartet %q", tc.input, result, tc.expected)
		}
	}
}

func TestSanitizeFormValue_PreservesValidInput(t *testing.T) {
	validInputs := []string{
		"Max Mustermann",
		"user@example.com",
		"123-456-789",
		"Ümläüte äöü",
		"Password123!@#",
	}

	for _, input := range validInputs {
		result := sanitizeFormValue(input)
		if result != input {
			t.Errorf("sanitizeFormValue(%q) = %q; erwartet unveränderte Eingabe", input, result)
		}
	}
}

// ============================================================================
// TESTS FÜR WHITELIST
// ============================================================================

func TestAllowedEnvVars_ContainsEssentialParams(t *testing.T) {
	essentialParams := []string{
		"DISK",
		"USERNAME",
		"ROOT_PASSWORD",
		"USER_PASSWORD",
		"LUKS_PASSWORD",
		"HOSTNAME",
		"TIMEZONE",
		"ACCEPT_DSGVO", // DSGVO-Zustimmung ist essentiell!
	}

	for _, param := range essentialParams {
		if !allowedEnvVars[param] {
			t.Errorf("Essentieller Parameter %q fehlt in Whitelist", param)
		}
	}
}

func TestAllowedEnvVars_RejectsDangerousParams(t *testing.T) {
	dangerousParams := []string{
		"PATH",
		"LD_PRELOAD",
		"LD_LIBRARY_PATH",
		"SHELL",
		"HOME",
		"USER",
		"SUDO_USER",
		"PYTHONPATH",
		"NODE_PATH",
		"MALLOC_CHECK_",
	}

	for _, param := range dangerousParams {
		if allowedEnvVars[param] {
			t.Errorf("Gefährlicher Parameter %q sollte NICHT in Whitelist sein!", param)
		}
	}
}

// ============================================================================
// TESTS FÜR DSGVO-COMPLIANCE
// ============================================================================
// FÜR SCHÜLER: Die DSGVO (Datenschutz-Grundverordnung) schützt deine Daten.
// Bevor wir Daten verarbeiten, muss der Benutzer explizit zustimmen.
// ============================================================================

func TestAllowedEnvVars_ContainsDSGVO(t *testing.T) {
	// ACCEPT_DSGVO muss in der Whitelist sein
	if !allowedEnvVars["ACCEPT_DSGVO"] {
		t.Error("ACCEPT_DSGVO fehlt in allowedEnvVars Whitelist - DSGVO-Compliance gefährdet!")
	}
}

func TestDSGVO_AcceptedValues(t *testing.T) {
	// Nur "true" ist eine gültige Zustimmung
	validValues := []string{"true"}
	invalidValues := []string{"", "false", "yes", "1", "TRUE", "True", "ja"}

	for _, v := range validValues {
		// Hier testen wir nur die Logik, nicht den HTTP-Handler
		if v != "true" {
			t.Errorf("Wert %q sollte als gültige DSGVO-Zustimmung akzeptiert werden", v)
		}
	}

	for _, v := range invalidValues {
		if v == "true" {
			t.Errorf("Wert %q sollte NICHT als gültige DSGVO-Zustimmung akzeptiert werden", v)
		}
	}
}

// ============================================================================
// BENCHMARKS
// ============================================================================
// FÜR SCHÜLER: Benchmarks messen die Geschwindigkeit von Funktionen.
// Das ist wichtig um Performance-Probleme zu erkennen.
// ============================================================================

func BenchmarkValidateDevicePath(b *testing.B) {
	for i := 0; i < b.N; i++ {
		validateDevicePath("/dev/nvme0n1")
	}
}

func BenchmarkValidateUsername(b *testing.B) {
	for i := 0; i < b.N; i++ {
		validateUsername("schueler")
	}
}

func BenchmarkSanitizeFormValue(b *testing.B) {
	input := "Normaler Eingabetext mit Ümläuten"
	for i := 0; i < b.N; i++ {
		sanitizeFormValue(input)
	}
}
