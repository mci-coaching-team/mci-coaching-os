// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - Context Tests
============================================================================
Diese Datei enthält Tests für den Backend-Context.

Copyright (C) 2026 Meik Cierpka
Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was testet diese Datei?
============================================================================
Diese Tests prüfen die Thread-Sicherheit des Contexts:
- Können mehrere Goroutinen gleichzeitig auf den Context zugreifen?
- Werden Parameter korrekt gespeichert und gelesen?
- Funktioniert das Zurücksetzen des Contexts?

Thread-Sicherheit ist wichtig, weil ein Webserver viele
Anfragen gleichzeitig bearbeiten muss!
============================================================================
*/

import (
	"os/exec"
	"sync"
	"testing"
)

// ============================================================================
// TESTS FÜR CONTEXT-ERSTELLUNG
// ============================================================================

func TestNewContext_Initialization(t *testing.T) {
	ctx := NewContext()

	if ctx == nil {
		t.Fatal("NewContext() returned nil")
	}

	// Prüfe Standardwerte
	if ctx.RunningCmd != nil {
		t.Error("RunningCmd sollte nil sein")
	}

	if ctx.RunningParameters == nil {
		t.Fatal("RunningParameters sollte initialisiert sein")
	}

	// NON_INTERACTIVE sollte standardmäßig gesetzt sein
	if val, ok := ctx.RunningParameters["NON_INTERACTIVE"]; !ok || val != "yes" {
		t.Errorf("NON_INTERACTIVE = %q; erwartet 'yes'", val)
	}

	if ctx.Websockets == nil {
		t.Error("Websockets sollte initialisiert sein")
	}

	if ctx.WsHandlers == nil {
		t.Error("WsHandlers sollte initialisiert sein")
	}

	if ctx.Ctx == nil {
		t.Error("Ctx sollte initialisiert sein")
	}
}

// ============================================================================
// TESTS FÜR PARAMETER-VERWALTUNG
// ============================================================================

func TestContext_SetAndGetParameter(t *testing.T) {
	ctx := NewContext()

	// Parameter setzen
	ctx.SetParameter("DISK", "/dev/sda")
	ctx.SetParameter("USERNAME", "testuser")

	// Parameter lesen
	disk, ok := ctx.GetParameter("DISK")
	if !ok {
		t.Error("DISK Parameter nicht gefunden")
	}
	if disk != "/dev/sda" {
		t.Errorf("DISK = %q; erwartet '/dev/sda'", disk)
	}

	username, ok := ctx.GetParameter("USERNAME")
	if !ok {
		t.Error("USERNAME Parameter nicht gefunden")
	}
	if username != "testuser" {
		t.Errorf("USERNAME = %q; erwartet 'testuser'", username)
	}

	// Nicht existierender Parameter
	_, ok = ctx.GetParameter("NONEXISTENT")
	if ok {
		t.Error("NONEXISTENT sollte nicht existieren")
	}
}

func TestContext_GetAllParameters(t *testing.T) {
	ctx := NewContext()

	ctx.SetParameter("KEY1", "value1")
	ctx.SetParameter("KEY2", "value2")

	params := ctx.GetAllParameters()

	// Prüfe ob Kopie unabhängig ist
	params["KEY3"] = "value3"

	_, ok := ctx.GetParameter("KEY3")
	if ok {
		t.Error("Änderungen an GetAllParameters() sollten den Context nicht beeinflussen")
	}
}

func TestContext_OverwriteParameter(t *testing.T) {
	ctx := NewContext()

	ctx.SetParameter("TEST", "original")
	ctx.SetParameter("TEST", "updated")

	val, _ := ctx.GetParameter("TEST")
	if val != "updated" {
		t.Errorf("TEST = %q; erwartet 'updated'", val)
	}
}

// ============================================================================
// TESTS FÜR RUNNING-CMD VERWALTUNG
// ============================================================================

func TestContext_IsRunning_NoCmd(t *testing.T) {
	ctx := NewContext()

	if ctx.IsRunning() {
		t.Error("IsRunning() sollte false sein wenn kein Befehl läuft")
	}
}

func TestContext_SetAndGetRunningCmd(t *testing.T) {
	ctx := NewContext()

	// Simuliere einen laufenden Befehl
	cmd := exec.Command("echo", "test")
	ctx.SetRunningCmd(cmd)

	got := ctx.GetRunningCmd()
	if got != cmd {
		t.Error("GetRunningCmd() sollte den gesetzten Befehl zurückgeben")
	}
}

func TestContext_ClearRunningCmd(t *testing.T) {
	ctx := NewContext()

	// Setze Befehl und Ausgabe
	cmd := exec.Command("echo", "test")
	ctx.SetRunningCmd(cmd)
	ctx.CmdOutput.WriteString("Test output")

	// Lösche alles
	ctx.ClearRunningCmd()

	if ctx.GetRunningCmd() != nil {
		t.Error("RunningCmd sollte nach Clear nil sein")
	}

	if ctx.CmdOutput.Len() != 0 {
		t.Error("CmdOutput sollte nach Clear leer sein")
	}
}

// ============================================================================
// TESTS FÜR THREAD-SICHERHEIT
// ============================================================================
// FÜR SCHÜLER: Diese Tests prüfen ob mehrere Goroutinen
// gleichzeitig auf den Context zugreifen können ohne Fehler.
// ============================================================================

func TestContext_ConcurrentParameterAccess(t *testing.T) {
	ctx := NewContext()
	var wg sync.WaitGroup
	const numGoroutines = 100

	// Starte viele Goroutinen die gleichzeitig schreiben
	for i := 0; i < numGoroutines; i++ {
		wg.Add(1)
		go func(n int) {
			defer wg.Done()
			key := "KEY"
			value := "value"
			ctx.SetParameter(key, value)
			ctx.GetParameter(key)
		}(i)
	}

	wg.Wait()
	// Test ist erfolgreich wenn kein Race Condition Panic auftritt
}

func TestContext_ConcurrentIsRunning(t *testing.T) {
	ctx := NewContext()
	var wg sync.WaitGroup
	const numGoroutines = 100

	for i := 0; i < numGoroutines; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			_ = ctx.IsRunning()
		}()
	}

	wg.Wait()
}

func TestContext_ConcurrentGetAllParameters(t *testing.T) {
	ctx := NewContext()
	var wg sync.WaitGroup
	const numGoroutines = 50

	// Halb Schreiber, halb Leser
	for i := 0; i < numGoroutines; i++ {
		wg.Add(2)
		go func(n int) {
			defer wg.Done()
			ctx.SetParameter("KEY", "value")
		}(i)
		go func() {
			defer wg.Done()
			_ = ctx.GetAllParameters()
		}()
	}

	wg.Wait()
}

// ============================================================================
// BENCHMARKS FÜR CONTEXT-OPERATIONEN
// ============================================================================

func BenchmarkContext_SetParameter(b *testing.B) {
	ctx := NewContext()
	for i := 0; i < b.N; i++ {
		ctx.SetParameter("DISK", "/dev/sda")
	}
}

func BenchmarkContext_GetParameter(b *testing.B) {
	ctx := NewContext()
	ctx.SetParameter("DISK", "/dev/sda")
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		ctx.GetParameter("DISK")
	}
}

func BenchmarkContext_GetAllParameters(b *testing.B) {
	ctx := NewContext()
	ctx.SetParameter("DISK", "/dev/sda")
	ctx.SetParameter("USERNAME", "test")
	ctx.SetParameter("HOSTNAME", "pc")
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		_ = ctx.GetAllParameters()
	}
}

func BenchmarkContext_IsRunning(b *testing.B) {
	ctx := NewContext()
	for i := 0; i < b.N; i++ {
		_ = ctx.IsRunning()
	}
}
