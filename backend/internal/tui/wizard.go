// Package tui enthält die Terminal-Benutzeroberfläche.
package tui

/*
============================================================================
MCI COACHING OS - TUI Wizard
============================================================================
Diese Datei implementiert die mehrseitige Navigation für die TUI.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was ist ein Wizard?
============================================================================
Ein Wizard (Assistent) führt den Benutzer Schritt für Schritt durch
einen komplexen Prozess. Jede Seite zeigt nur die relevanten Optionen.

Navigation:
- F1-F5: Direkt zur Seite springen
- Next/Back: Vor/Zurück navigieren
============================================================================
*/

import (
	"fmt"

	"github.com/gdamore/tcell/v2"
	"github.com/rivo/tview"
)

// Wizard verwaltet die mehrseitige Navigation
type Wizard struct {
	pageNames     []string
	forms         []*tview.Form
	pagesContents []tview.Primitive
	Footer        *tview.TextView
	pages         *tview.Pages
	currentPage   int
}

// NewWizard erstellt einen neuen Wizard
func NewWizard() Wizard {
	return Wizard{
		pageNames:     make([]string, 0),
		forms:         make([]*tview.Form, 0),
		pagesContents: make([]tview.Primitive, 0),
		Footer:        tview.NewTextView().SetDynamicColors(true),
		pages:         nil,
		currentPage:   0,
	}
}

// AddForm fügt eine neue Seite mit einem Formular hinzu
func (w *Wizard) AddForm(name string, form *tview.Form) *Wizard {
	return w.AddPage(name, form, form)
}

// AddPage fügt eine neue Seite mit beliebigem Inhalt hinzu
func (w *Wizard) AddPage(name string, form *tview.Form, item tview.Primitive) *Wizard {
	w.pageNames = append(w.pageNames, name)
	w.forms = append(w.forms, form)
	w.pagesContents = append(w.pagesContents, item)
	return w
}

// MakePages erstellt das Pages-Widget mit allen Seiten
func (w *Wizard) MakePages() *tview.Pages {
	w.pages = tview.NewPages()

	for i := range w.forms {
		form := w.forms[i]
		item := w.pagesContents[i]

		visible := i == 0
		hasNext := i < len(w.forms)-1
		hasPrev := i > 0

		// Navigation-Buttons hinzufügen
		if hasPrev {
			pageIndex := i // Kopie für Closure
			form.AddButton("Zurück", func() {
				w.SwitchToPage(pageIndex - 1)
			})
		}
		if hasNext {
			pageIndex := i // Kopie für Closure
			form.AddButton("Weiter", func() {
				w.SwitchToPage(pageIndex + 1)
			})
		}

		w.pages.AddPage(w.pageNames[i], item, true, visible)
	}

	w.updateFooter()
	return w.pages
}

// SwitchToPage wechselt zu einer bestimmten Seite
func (w *Wizard) SwitchToPage(i int) {
	w.currentPage = i
	w.pages.SwitchToPage(w.pageNames[i])
	w.updateFooter()
}

// updateFooter aktualisiert die Fußzeile mit der Seitennavigation
func (w *Wizard) updateFooter() {
	w.Footer.Clear()

	for i, name := range w.pageNames {
		var highlight string
		if i == w.currentPage {
			highlight = "[:red]"
		} else {
			highlight = ""
		}
		w.Footer.Write([]byte(fmt.Sprintf(" [:blue]F%d[-:-]%s %s [-:-] ", i+1, highlight, name)))
	}
}

// InputCapture verarbeitet Tastatureingaben für die Navigation
func (w *Wizard) InputCapture(event *tcell.EventKey) *tcell.EventKey {
	fIndex := int(event.Key()) - int(tcell.KeyF1)
	if fIndex >= 0 && fIndex < len(w.pageNames) {
		w.SwitchToPage(fIndex)
		return nil
	}
	return event
}
