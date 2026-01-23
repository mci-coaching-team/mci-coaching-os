// Package tui enthält die Terminal-Benutzeroberfläche.
package tui

/*
============================================================================
MCI COACHING OS - TUI Passwort-Komponente
============================================================================
Diese Datei implementiert die Passwort-Eingabe für die Terminal-Oberfläche.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was macht diese Datei?
============================================================================
Diese Datei erstellt Passwort-Eingabefelder für die TUI.

Funktionen:
  - Fügt zwei Passwort-Felder zum Formular hinzu
  - Das erste Feld ist für die Eingabe des Passworts
  - Das zweite Feld ist für die Wiederholung (zur Bestätigung)
  - Wenn beide Passwörter nicht übereinstimmen, wird eine Warnung angezeigt
============================================================================
*/

import (
	"fmt"

	"github.com/rivo/tview"
)

// Password speichert die Daten für ein Passwort-Eingabefeld-Paar
type Password struct {
	form          *tview.Form
	changed       func(text string)
	valid         func(valid bool)
	value1        string
	value2        string
	formItemIndex int
	label2Ok      string
	label2Nok     string
}

// AddPasswordToForm fügt zwei Passwort-Felder zu einem Formular hinzu
func AddPasswordToForm(form *tview.Form, label string, value string,
	changed func(text string), valid func(valid bool)) {

	p := Password{
		form:          form,
		changed:       changed,
		valid:         valid,
		value1:        value,
		value2:        value,
		formItemIndex: form.GetFormItemCount(),
		label2Ok:      fmt.Sprintf("%s (wiederholen)", label),
		label2Nok:     fmt.Sprintf("%s (STIMMT NICHT)", label),
	}

	// Erstes Passwort-Feld
	form.AddPasswordField(label, value, 0, '*', func(text string) {
		p.value1 = text
		p.changedFunc()
	})

	// Zweites Passwort-Feld (Wiederholung)
	form.AddPasswordField(p.label2Ok, value, 0, '*', func(text string) {
		p.value2 = text
		p.changedFunc()
	})
}

// changedFunc wird aufgerufen wenn sich eines der Passwort-Felder ändert
func (p *Password) changedFunc() {
	if p.value1 == p.value2 {
		// Passwörter stimmen überein
		p.changed(p.value1)
		p.valid(true)
		p.inputField(1).SetLabel(p.label2Ok)
	} else {
		// Passwörter stimmen NICHT überein
		p.changed("")
		p.valid(false)
		p.inputField(1).SetLabel(p.label2Nok)
	}
}

// inputField gibt das Eingabefeld an einem bestimmten Index zurück
func (p *Password) inputField(index int) *tview.InputField {
	item := p.form.GetFormItem(p.formItemIndex + index)
	inputField, ok := item.(*tview.InputField)
	if !ok {
		panic("Interner Fehler: AddPasswordField fügt kein InputField hinzu?")
	}
	return inputField
}
