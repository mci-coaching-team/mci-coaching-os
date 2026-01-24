// Package tui enthält die Terminal-Benutzeroberfläche.
package tui

/*
============================================================================
MCI COACHING OS - TUI Tests
============================================================================
Diese Datei enthält Tests für die Terminal-Benutzeroberfläche.

Copyright (C) 2026 Meik Cierpka
Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was testen wir hier?
============================================================================
Diese Tests prüfen:
- Die Log-Funktion für Ausgaben
- Den Wizard für die Seitennavigation
- Die Error-Typen für Fehlerbehandlung
============================================================================
*/

import (
	"bytes"
	"errors"
	"testing"

	"github.com/gdamore/tcell/v2"
	"github.com/rivo/tview"
)

// ============================================================================
// TESTS FÜR LOG-FUNKTION
// ============================================================================

func TestLog_SimpleMessage(t *testing.T) {
	var buf bytes.Buffer
	Log(&buf, "Hallo Welt")

	expected := "Hallo Welt\n"
	if buf.String() != expected {
		t.Errorf("Log() = %q; erwartet %q", buf.String(), expected)
	}
}

func TestLog_WithFormatArgs(t *testing.T) {
	var buf bytes.Buffer
	Log(&buf, "Wert: %d, Text: %s", 42, "test")

	expected := "Wert: 42, Text: test\n"
	if buf.String() != expected {
		t.Errorf("Log() = %q; erwartet %q", buf.String(), expected)
	}
}

func TestLog_MultipleMessages(t *testing.T) {
	var buf bytes.Buffer
	Log(&buf, "Zeile 1")
	Log(&buf, "Zeile 2")
	Log(&buf, "Zeile 3")

	expected := "Zeile 1\nZeile 2\nZeile 3\n"
	if buf.String() != expected {
		t.Errorf("Log() mehrere Zeilen = %q; erwartet %q", buf.String(), expected)
	}
}

// ============================================================================
// TESTS FÜR ERROR-TYPEN
// ============================================================================

func TestErrInvalidURL(t *testing.T) {
	if ErrInvalidURL.Error() != "ungültige Backend-URL" {
		t.Errorf("ErrInvalidURL = %q; erwartet 'ungültige Backend-URL'", ErrInvalidURL.Error())
	}
}

func TestErrBackendConnection(t *testing.T) {
	if ErrBackendConnection.Error() != "keine Verbindung zum Backend möglich" {
		t.Errorf("ErrBackendConnection = %q; erwartet 'keine Verbindung zum Backend möglich'",
			ErrBackendConnection.Error())
	}
}

func TestErrorWrapping(t *testing.T) {
	// Test dass Fehler korrekt gewrappt werden können
	wrappedErr := errors.New("original error")
	testErr := errors.Join(ErrInvalidURL, wrappedErr)

	if !errors.Is(testErr, ErrInvalidURL) {
		t.Error("errors.Is(testErr, ErrInvalidURL) sollte true sein")
	}
}

// ============================================================================
// TESTS FÜR WIZARD
// ============================================================================

func TestNewWizard(t *testing.T) {
	w := NewWizard()

	if len(w.pageNames) != 0 {
		t.Errorf("NewWizard().pageNames sollte leer sein, hat %d Elemente", len(w.pageNames))
	}
	if len(w.forms) != 0 {
		t.Errorf("NewWizard().forms sollte leer sein, hat %d Elemente", len(w.forms))
	}
	if w.currentPage != 0 {
		t.Errorf("NewWizard().currentPage = %d; erwartet 0", w.currentPage)
	}
	if w.Footer == nil {
		t.Error("NewWizard().Footer sollte nicht nil sein")
	}
}

func TestWizard_AddForm(t *testing.T) {
	w := NewWizard()
	form1 := tview.NewForm()
	form2 := tview.NewForm()

	w.AddForm("Seite 1", form1)
	w.AddForm("Seite 2", form2)

	if len(w.pageNames) != 2 {
		t.Errorf("Wizard hat %d Seiten; erwartet 2", len(w.pageNames))
	}
	if w.pageNames[0] != "Seite 1" {
		t.Errorf("Seite 0 = %q; erwartet 'Seite 1'", w.pageNames[0])
	}
	if w.pageNames[1] != "Seite 2" {
		t.Errorf("Seite 1 = %q; erwartet 'Seite 2'", w.pageNames[1])
	}
}

func TestWizard_AddPage(t *testing.T) {
	w := NewWizard()
	form := tview.NewForm()
	flex := tview.NewFlex()

	// AddPage erlaubt unterschiedliche Primitives für Form und Anzeige
	w.AddPage("Komplexe Seite", form, flex)

	if len(w.pageNames) != 1 {
		t.Errorf("Wizard hat %d Seiten; erwartet 1", len(w.pageNames))
	}
	if w.forms[0] != form {
		t.Error("Form wurde nicht korrekt gespeichert")
	}
	if w.pagesContents[0] != flex {
		t.Error("Page content wurde nicht korrekt gespeichert")
	}
}

func TestWizard_MakePages(t *testing.T) {
	w := NewWizard()
	w.AddForm("Seite 1", tview.NewForm())
	w.AddForm("Seite 2", tview.NewForm())
	w.AddForm("Seite 3", tview.NewForm())

	pages := w.MakePages()

	if pages == nil {
		t.Fatal("MakePages() sollte nicht nil zurückgeben")
	}

	// Prüfen ob alle Seiten erstellt wurden
	if pages.GetPageCount() != 3 {
		t.Errorf("Pages hat %d Seiten; erwartet 3", pages.GetPageCount())
	}
}

func TestWizard_SwitchToPage(t *testing.T) {
	w := NewWizard()
	w.AddForm("Seite 1", tview.NewForm())
	w.AddForm("Seite 2", tview.NewForm())
	w.AddForm("Seite 3", tview.NewForm())
	w.MakePages()

	// Zur Seite 2 wechseln
	w.SwitchToPage(1)
	if w.currentPage != 1 {
		t.Errorf("currentPage = %d; erwartet 1", w.currentPage)
	}

	// Zur Seite 3 wechseln
	w.SwitchToPage(2)
	if w.currentPage != 2 {
		t.Errorf("currentPage = %d; erwartet 2", w.currentPage)
	}

	// Zurück zur Seite 1
	w.SwitchToPage(0)
	if w.currentPage != 0 {
		t.Errorf("currentPage = %d; erwartet 0", w.currentPage)
	}
}

func TestWizard_InputCapture_FunctionKeys(t *testing.T) {
	w := NewWizard()
	w.AddForm("Seite 1", tview.NewForm())
	w.AddForm("Seite 2", tview.NewForm())
	w.AddForm("Seite 3", tview.NewForm())
	w.MakePages()

	testCases := []struct {
		key          tcell.Key
		expectedPage int
	}{
		{tcell.KeyF1, 0},
		{tcell.KeyF2, 1},
		{tcell.KeyF3, 2},
	}

	for _, tc := range testCases {
		event := tcell.NewEventKey(tc.key, 0, tcell.ModNone)
		result := w.InputCapture(event)

		if result != nil {
			t.Errorf("InputCapture(F%d) sollte nil zurückgeben", tc.expectedPage+1)
		}
		if w.currentPage != tc.expectedPage {
			t.Errorf("Nach F%d: currentPage = %d; erwartet %d",
				tc.expectedPage+1, w.currentPage, tc.expectedPage)
		}
	}
}

func TestWizard_InputCapture_NonFunctionKey(t *testing.T) {
	w := NewWizard()
	w.AddForm("Seite 1", tview.NewForm())
	w.MakePages()

	// Normale Taste sollte durchgereicht werden
	event := tcell.NewEventKey(tcell.KeyEnter, 0, tcell.ModNone)
	result := w.InputCapture(event)

	if result != event {
		t.Error("InputCapture sollte non-function keys durchreichen")
	}
}

func TestWizard_InputCapture_InvalidFunctionKey(t *testing.T) {
	w := NewWizard()
	w.AddForm("Seite 1", tview.NewForm())
	w.MakePages()

	// F5 für einen Wizard mit nur einer Seite
	event := tcell.NewEventKey(tcell.KeyF5, 0, tcell.ModNone)
	result := w.InputCapture(event)

	// Sollte durchgereicht werden, da F5 außerhalb des Bereichs ist
	if result != event {
		t.Error("InputCapture sollte ungültige F-Tasten durchreichen")
	}
}

// ============================================================================
// TESTS FÜR CHAINING
// ============================================================================

func TestWizard_MethodChaining(t *testing.T) {
	// Teste dass Method-Chaining funktioniert
	w := NewWizard()
	result := w.AddForm("Seite 1", tview.NewForm()).
		AddForm("Seite 2", tview.NewForm()).
		AddForm("Seite 3", tview.NewForm())

	if result != &w {
		t.Error("AddForm sollte *Wizard zurückgeben für Method-Chaining")
	}
	if len(w.pageNames) != 3 {
		t.Errorf("Nach Chaining: %d Seiten; erwartet 3", len(w.pageNames))
	}
}

// ============================================================================
// BENCHMARKS
// ============================================================================

func BenchmarkLog(b *testing.B) {
	var buf bytes.Buffer
	for i := 0; i < b.N; i++ {
		Log(&buf, "Benchmark-Nachricht: %d", i)
	}
}

func BenchmarkWizard_SwitchToPage(b *testing.B) {
	w := NewWizard()
	for i := 0; i < 10; i++ {
		w.AddForm("Seite", tview.NewForm())
	}
	w.MakePages()

	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		w.SwitchToPage(i % 10)
	}
}
