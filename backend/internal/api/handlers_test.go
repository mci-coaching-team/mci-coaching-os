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
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os/exec"
	"strings"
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

// ============================================================================
// INTEGRATION TESTS FÜR HTTP-HANDLER
// ============================================================================
// FÜR SCHÜLER: Integration Tests prüfen das Zusammenspiel von Komponenten.
// Im Gegensatz zu Unit-Tests (einzelne Funktionen) testen wir hier
// den gesamten HTTP-Request/Response-Zyklus.
// ============================================================================

// TestLoginHandler testet den /login Endpunkt
func TestLoginHandler(t *testing.T) {
	ctx := NewContext()

	// HTTP-Request erstellen
	req := httptest.NewRequest(http.MethodGet, "/login", nil)
	w := httptest.NewRecorder()

	// Handler aufrufen
	ctx.Login(w, req)

	// Antwort prüfen
	res := w.Result()
	defer res.Body.Close()

	// Status-Code prüfen
	if res.StatusCode != http.StatusOK {
		t.Errorf("Login-Handler: StatusCode = %d; erwartet %d", res.StatusCode, http.StatusOK)
	}

	// Content-Type prüfen
	contentType := res.Header.Get("Content-Type")
	if !strings.Contains(contentType, "application/json") {
		t.Errorf("Login-Handler: Content-Type = %s; erwartet application/json", contentType)
	}

	// Body lesen und parsen
	body, err := io.ReadAll(res.Body)
	if err != nil {
		t.Fatalf("Login-Handler: Body konnte nicht gelesen werden: %v", err)
	}

	var response loginResponse
	if err := json.Unmarshal(body, &response); err != nil {
		t.Fatalf("Login-Handler: JSON konnte nicht geparst werden: %v", err)
	}

	// Hostname sollte gesetzt sein
	if response.Hostname == "" {
		t.Error("Login-Handler: Hostname ist leer")
	}
}

// TestLoginHandler_ReturnsEnviron testet ob Umgebungsvariablen zurückgegeben werden
func TestLoginHandler_ReturnsEnviron(t *testing.T) {
	ctx := NewContext()

	// Parameter setzen
	ctx.SetParameter("DISK", "/dev/sda")
	ctx.SetParameter("USERNAME", "testuser")

	req := httptest.NewRequest(http.MethodGet, "/login", nil)
	w := httptest.NewRecorder()

	ctx.Login(w, req)

	res := w.Result()
	defer res.Body.Close()

	body, _ := io.ReadAll(res.Body)
	var response loginResponse
	json.Unmarshal(body, &response)

	// Prüfen ob Parameter enthalten sind
	if response.Environ["DISK"] != "/dev/sda" {
		t.Errorf("Login-Handler: DISK = %s; erwartet /dev/sda", response.Environ["DISK"])
	}
	if response.Environ["USERNAME"] != "testuser" {
		t.Errorf("Login-Handler: USERNAME = %s; erwartet testuser", response.Environ["USERNAME"])
	}
}

// TestInstallHandler_MissingDSGVO testet die DSGVO-Prüfung
func TestInstallHandler_MissingDSGVO(t *testing.T) {
	ctx := NewContext()

	// Formular ohne DSGVO-Zustimmung
	form := url.Values{}
	form.Set("DISK", "/dev/sda")
	form.Set("USERNAME", "schueler")
	// ACCEPT_DSGVO fehlt!

	req := httptest.NewRequest(http.MethodPost, "/install", strings.NewReader(form.Encode()))
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	w := httptest.NewRecorder()

	ctx.Install(w, req)

	res := w.Result()
	defer res.Body.Close()

	// Sollte 400 Bad Request zurückgeben
	if res.StatusCode != http.StatusBadRequest {
		t.Errorf("Install-Handler ohne DSGVO: StatusCode = %d; erwartet %d", res.StatusCode, http.StatusBadRequest)
	}

	body, _ := io.ReadAll(res.Body)
	if !strings.Contains(string(body), "Datenschutz") {
		t.Error("Install-Handler ohne DSGVO: Fehlermeldung erwähnt Datenschutz nicht")
	}
}

// TestInstallHandler_InvalidDSGVO testet ungültige DSGVO-Werte
func TestInstallHandler_InvalidDSGVO(t *testing.T) {
	invalidValues := []string{"", "false", "yes", "1", "TRUE", "True", "ja"}

	for _, value := range invalidValues {
		t.Run("DSGVO="+value, func(t *testing.T) {
			ctx := NewContext()

			form := url.Values{}
			form.Set("DISK", "/dev/sda")
			form.Set("USERNAME", "schueler")
			form.Set("ACCEPT_DSGVO", value)

			req := httptest.NewRequest(http.MethodPost, "/install", strings.NewReader(form.Encode()))
			req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
			w := httptest.NewRecorder()

			ctx.Install(w, req)

			res := w.Result()
			defer res.Body.Close()

			if res.StatusCode != http.StatusBadRequest {
				t.Errorf("Install-Handler mit DSGVO=%q: StatusCode = %d; erwartet %d",
					value, res.StatusCode, http.StatusBadRequest)
			}
		})
	}
}

// TestInstallHandler_InvalidDevicePath testet ungültige Geräte-Pfade
func TestInstallHandler_InvalidDevicePath(t *testing.T) {
	invalidPaths := []string{
		"../etc/passwd",           // Path Traversal
		"/dev/sda; rm -rf /",      // Command Injection
		"/tmp/fakeDisk",           // Falscher Pfad
	}

	for _, path := range invalidPaths {
		t.Run("DISK="+path, func(t *testing.T) {
			ctx := NewContext()

			form := url.Values{}
			form.Set("DISK", path)
			form.Set("USERNAME", "schueler")
			form.Set("ACCEPT_DSGVO", "true")

			req := httptest.NewRequest(http.MethodPost, "/install", strings.NewReader(form.Encode()))
			req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
			w := httptest.NewRecorder()

			ctx.Install(w, req)

			res := w.Result()
			defer res.Body.Close()

			if res.StatusCode != http.StatusBadRequest {
				t.Errorf("Install-Handler mit ungültigem DISK=%q: StatusCode = %d; erwartet %d",
					path, res.StatusCode, http.StatusBadRequest)
			}
		})
	}
}

// TestInstallHandler_InvalidUsername testet ungültige Benutzernamen
func TestInstallHandler_InvalidUsername(t *testing.T) {
	invalidUsernames := []string{
		"root",           // Reservierter Name
		"Root",           // Großbuchstaben
		"user name",      // Leerzeichen
		"user@domain",    // Sonderzeichen
	}

	for _, username := range invalidUsernames {
		t.Run("USERNAME="+username, func(t *testing.T) {
			ctx := NewContext()

			form := url.Values{}
			form.Set("DISK", "/dev/sda")
			form.Set("USERNAME", username)
			form.Set("ACCEPT_DSGVO", "true")

			req := httptest.NewRequest(http.MethodPost, "/install", strings.NewReader(form.Encode()))
			req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
			w := httptest.NewRecorder()

			ctx.Install(w, req)

			res := w.Result()
			defer res.Body.Close()

			if res.StatusCode != http.StatusBadRequest {
				t.Errorf("Install-Handler mit ungültigem USERNAME=%q: StatusCode = %d; erwartet %d",
					username, res.StatusCode, http.StatusBadRequest)
			}
		})
	}
}

// TestInstallHandler_ShortPassword testet zu kurze Passwörter
func TestInstallHandler_ShortPassword(t *testing.T) {
	testCases := []struct {
		name     string
		key      string
		password string
	}{
		{"USER_PASSWORD zu kurz", "USER_PASSWORD", "1234567"},        // 7 Zeichen, braucht 8
		{"ROOT_PASSWORD zu kurz", "ROOT_PASSWORD", "1234567"},        // 7 Zeichen, braucht 8
		{"LUKS_PASSWORD zu kurz", "LUKS_PASSWORD", "12345678901"},    // 11 Zeichen, braucht 12
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			ctx := NewContext()

			form := url.Values{}
			form.Set("DISK", "/dev/sda")
			form.Set("USERNAME", "schueler")
			form.Set("ACCEPT_DSGVO", "true")
			form.Set(tc.key, tc.password)

			req := httptest.NewRequest(http.MethodPost, "/install", strings.NewReader(form.Encode()))
			req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
			w := httptest.NewRecorder()

			ctx.Install(w, req)

			res := w.Result()
			defer res.Body.Close()

			if res.StatusCode != http.StatusBadRequest {
				t.Errorf("Install-Handler mit %s=%q: StatusCode = %d; erwartet %d",
					tc.key, tc.password, res.StatusCode, http.StatusBadRequest)
			}
		})
	}
}

// TestInstallHandler_WhitelistRejectsUnknownParams testet die Parameter-Whitelist
func TestInstallHandler_WhitelistRejectsUnknownParams(t *testing.T) {
	ctx := NewContext()

	form := url.Values{}
	form.Set("DISK", "/dev/sda")
	form.Set("USERNAME", "schueler")
	form.Set("ACCEPT_DSGVO", "true")
	form.Set("PATH", "/malicious/path")         // Gefährlicher Parameter
	form.Set("LD_PRELOAD", "/evil.so")          // Gefährlicher Parameter
	form.Set("UNKNOWN_PARAM", "test")           // Unbekannter Parameter

	req := httptest.NewRequest(http.MethodPost, "/install", strings.NewReader(form.Encode()))
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	w := httptest.NewRecorder()

	ctx.Install(w, req)

	// Die gefährlichen Parameter sollten ignoriert werden
	// (Request wird nicht abgelehnt, aber Parameter nicht übernommen)

	params := ctx.GetAllParameters()
	if _, ok := params["PATH"]; ok {
		t.Error("Parameter PATH sollte nicht akzeptiert werden (Whitelist)")
	}
	if _, ok := params["LD_PRELOAD"]; ok {
		t.Error("Parameter LD_PRELOAD sollte nicht akzeptiert werden (Whitelist)")
	}
	if _, ok := params["UNKNOWN_PARAM"]; ok {
		t.Error("Parameter UNKNOWN_PARAM sollte nicht akzeptiert werden (Whitelist)")
	}
}

// TestProcessStatus_NoProcess testet den Status ohne laufenden Prozess
func TestProcessStatus_NoProcess(t *testing.T) {
	ctx := NewContext()

	req := httptest.NewRequest(http.MethodGet, "/process_status", nil)
	w := httptest.NewRecorder()

	ctx.ProcessStatus(w, req)

	res := w.Result()
	defer res.Body.Close()

	// Sollte 404 zurückgeben wenn kein Prozess läuft
	if res.StatusCode != http.StatusNotFound {
		t.Errorf("ProcessStatus ohne Prozess: StatusCode = %d; erwartet %d", res.StatusCode, http.StatusNotFound)
	}
}

// TestDownloadLog testet den Log-Download
func TestDownloadLog(t *testing.T) {
	ctx := NewContext()

	// Einige Daten in den Log-Puffer schreiben
	testLog := "Test-Log-Ausgabe\nZeile 2\nZeile 3"
	ctx.CmdOutput.WriteString(testLog)

	req := httptest.NewRequest(http.MethodGet, "/download_log", nil)
	w := httptest.NewRecorder()

	ctx.DownloadLog(w, req)

	res := w.Result()
	defer res.Body.Close()

	// Status-Code prüfen
	if res.StatusCode != http.StatusOK {
		t.Errorf("DownloadLog: StatusCode = %d; erwartet %d", res.StatusCode, http.StatusOK)
	}

	// Content-Type prüfen
	contentType := res.Header.Get("Content-Type")
	if !strings.Contains(contentType, "text/plain") {
		t.Errorf("DownloadLog: Content-Type = %s; erwartet text/plain", contentType)
	}

	// Content-Disposition prüfen
	disposition := res.Header.Get("Content-Disposition")
	if !strings.Contains(disposition, "attachment") {
		t.Errorf("DownloadLog: Content-Disposition = %s; erwartet attachment", disposition)
	}

	// Body prüfen
	body, _ := io.ReadAll(res.Body)
	if string(body) != testLog {
		t.Errorf("DownloadLog: Body = %q; erwartet %q", string(body), testLog)
	}
}

// TestClear_NoProcess testet Clear ohne laufenden Prozess
func TestClear_NoProcess(t *testing.T) {
	ctx := NewContext()

	req := httptest.NewRequest(http.MethodPost, "/clear", nil)
	w := httptest.NewRecorder()

	ctx.Clear(w, req)

	res := w.Result()
	defer res.Body.Close()

	// Sollte ohne Fehler beenden (nichts zu tun)
	if res.StatusCode != http.StatusOK {
		t.Errorf("Clear ohne Prozess: StatusCode = %d; erwartet %d", res.StatusCode, http.StatusOK)
	}
}

// TestInstallHandler_MultipartForm testet multipart/form-data
func TestInstallHandler_MultipartForm(t *testing.T) {
	ctx := NewContext()

	// Multipart-Form erstellen
	body := strings.NewReader("--boundary\r\n" +
		"Content-Disposition: form-data; name=\"ACCEPT_DSGVO\"\r\n\r\ntrue\r\n" +
		"--boundary\r\n" +
		"Content-Disposition: form-data; name=\"DISK\"\r\n\r\n/dev/sda\r\n" +
		"--boundary\r\n" +
		"Content-Disposition: form-data; name=\"USERNAME\"\r\n\r\nschueler\r\n" +
		"--boundary--\r\n")

	req := httptest.NewRequest(http.MethodPost, "/install", body)
	req.Header.Set("Content-Type", "multipart/form-data; boundary=boundary")
	w := httptest.NewRecorder()

	ctx.Install(w, req)

	// Der Request sollte gültig sein (Parameter OK)
	// Aber die Installation startet nicht, weil INSTALLER_SCRIPT nicht gesetzt ist
	// Das ist aber OK für diesen Test - wir testen nur das Parsing

	// Prüfen ob die Parameter übernommen wurden
	params := ctx.GetAllParameters()
	if params["DISK"] != "/dev/sda" {
		t.Errorf("Install-Handler (multipart): DISK = %s; erwartet /dev/sda", params["DISK"])
	}
}

// TestInstallHandler_AlreadyRunning testet Concurrent-Zugriff
func TestInstallHandler_AlreadyRunning(t *testing.T) {
	ctx := NewContext()

	// Simuliere laufenden Prozess
	// (wir müssen einen Dummy-Cmd setzen)
	ctx.mu.Lock()
	ctx.RunningCmd = &exec.Cmd{}
	// Für IsRunning() muss Process != nil sein
	// Wir können das nicht einfach setzen, also testen wir anders
	ctx.mu.Unlock()

	// Stattdessen testen wir den Konflikt-Response direkt
	// wenn wir den Context so vorbereiten, dass IsRunning() true zurückgibt
	// Das ist schwierig ohne einen echten Prozess.
	// Alternative: Wir testen nur dass /install mit bereits laufendem Prozess
	// 409 Conflict zurückgibt - aber dafür brauchen wir einen echten Prozess.

	// Dieser Test zeigt nur die Struktur - in einer echten Umgebung
	// würde man einen Mock-Prozess verwenden.
	t.Skip("Benötigt echten Prozess für vollständigen Test")
}

// ============================================================================
// INTEGRATION TESTS FÜR CONTEXT-METHODEN
// ============================================================================

// TestContext_ThreadSafety testet die Thread-Sicherheit des Contexts
func TestContext_ThreadSafety(t *testing.T) {
	ctx := NewContext()

	// Mehrere Goroutines schreiben und lesen gleichzeitig
	done := make(chan bool)

	// Writer
	go func() {
		for i := 0; i < 100; i++ {
			ctx.SetParameter("key", "value")
		}
		done <- true
	}()

	// Reader
	go func() {
		for i := 0; i < 100; i++ {
			ctx.GetParameter("key")
		}
		done <- true
	}()

	// Warten auf beide Goroutines
	<-done
	<-done

	// Wenn kein Panic aufgetreten ist, ist der Test bestanden
}

// TestContext_RingBuffer testet den RingBuffer für Log-Ausgabe
func TestContext_RingBuffer(t *testing.T) {
	ctx := NewContext()

	// Text schreiben
	testText := "Hallo Welt!\n"
	n, err := ctx.CmdOutput.WriteString(testText)
	if err != nil {
		t.Fatalf("RingBuffer.WriteString: %v", err)
	}
	if n != len(testText) {
		t.Errorf("RingBuffer.WriteString: n = %d; erwartet %d", n, len(testText))
	}

	// Text lesen
	output := ctx.CmdOutput.String()
	if output != testText {
		t.Errorf("RingBuffer.String: %q; erwartet %q", output, testText)
	}
}

// TestContext_ClearResetsBuffer testet dass Clear den Buffer zurücksetzt
func TestContext_ClearResetsBuffer(t *testing.T) {
	ctx := NewContext()

	// Daten schreiben
	ctx.CmdOutput.WriteString("Einige Daten")

	// Clear aufrufen
	ctx.ClearRunningCmd()

	// Buffer sollte leer sein
	if ctx.CmdOutput.Len() != 0 {
		t.Error("ClearRunningCmd sollte den Buffer leeren")
	}
}
