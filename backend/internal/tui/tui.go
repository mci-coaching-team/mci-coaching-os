// Package tui enthält die Terminal-Benutzeroberfläche.
package tui

/*
============================================================================
MCI COACHING OS - Text User Interface (TUI)
============================================================================
Diese Datei implementiert die Terminal-basierte Benutzeroberfläche.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was macht diese Datei?
============================================================================
Diese Datei erstellt eine textbasierte Benutzeroberfläche (TUI) mit der
Bibliothek "tview". Eine TUI läuft im Terminal und verwendet Tastatur
statt Maus zur Navigation.

Wichtige Konzepte:
  - tview: Eine Go-Bibliothek für Terminal-Oberflächen
  - Form: Ein Formular mit Eingabefeldern
  - Wizard: Eine mehrseitige Navigation (F1-F5 Tasten)
============================================================================
*/

import (
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/url"
	"strconv"

	"github.com/gdamore/tcell/v2"
	"github.com/rivo/tview"

	"github.com/r0b0/debian-installer/backend/internal/model"
	"github.com/r0b0/debian-installer/backend/internal/systemd"
)

// ErrInvalidURL wird zurückgegeben wenn die Backend-URL ungültig ist
var ErrInvalidURL = errors.New("ungültige Backend-URL")

// ErrBackendConnection wird zurückgegeben wenn keine Verbindung zum Backend möglich ist
var ErrBackendConnection = errors.New("keine Verbindung zum Backend möglich")

// Log schreibt eine formatierte Nachricht in das Log-Widget
func Log(l io.Writer, format string, args ...any) {
	_, _ = l.Write([]byte(fmt.Sprintf(format+"\n", args...)))
}

// Run startet die Terminal-Benutzeroberfläche
// Gibt einen Fehler zurück, wenn die Initialisierung fehlschlägt
func Run(baseUrlString *string) error {
	// URL parsen und validieren
	baseUrl, err := url.Parse(*baseUrlString)
	if err != nil {
		slog.Error("Ungültige Backend-URL", "url", *baseUrlString, "error", err)
		return fmt.Errorf("%w: %s", ErrInvalidURL, *baseUrlString)
	}

	// Verfügbare Festplatten vom Backend abrufen
	devices, deviceNames, err := GetAvailableDrives(baseUrl)
	if err != nil {
		slog.Error("Festplatten konnten nicht abgerufen werden", "error", err)
		return fmt.Errorf("%w: Festplatten konnten nicht abgerufen werden: %v", ErrBackendConnection, err)
	}

	// Konfiguration vom Backend laden
	m, err := LoginToBackend(baseUrl)
	if err != nil {
		slog.Error("Konfiguration konnte nicht geladen werden", "error", err)
		return fmt.Errorf("%w: Konfiguration konnte nicht geladen werden: %v", ErrBackendConnection, err)
	}

	// MCI-Farbe (Blau) für die Titelleiste
	mciBlueColour := tcell.NewRGBColor(0x1a, 0x5f, 0xb4)

	// TUI-Anwendung erstellen
	app := tview.NewApplication()

	// Log-Widget für Installer-Ausgabe
	logView := tview.NewTextView().
		SetScrollable(true).
		ScrollToEnd().
		SetLabelWidth(12).
		SetLabel(" Protokoll").
		SetChangedFunc(func() {
			app.Draw()
		})

	// Variable für Eingabe-Validierung
	dataOk := true

	// ========================================================================
	// FORMULAR 1: Zielgerät und Verschlüsselung
	// ========================================================================
	diskForm := tview.NewForm().
		AddDropDown("Gerät", deviceNames, model.GetSliceIndex(m.Disk, devices), func(_ string, optionIndex int) {
			m.Disk = devices[optionIndex]
		}).
		AddCheckbox("Verschlüsselung deaktivieren", m.DisableLuks == "true", func(checked bool) {
			if checked {
				m.DisableLuks = "true"
			} else {
				m.DisableLuks = "false"
			}
		})

	AddPasswordToForm(diskForm, "Verschlüsselungspasswort", m.LuksPassword, func(text string) {
		m.LuksPassword = text
	}, func(valid bool) {
		dataOk = valid
	})

	diskForm.AddCheckbox("Mit TPM entsperren", m.EnableTpm == "true", func(checked bool) {
		if checked {
			m.EnableTpm = "true"
		} else {
			m.EnableTpm = "false"
		}
	})

	// ========================================================================
	// FORMULAR 2: Benutzer-Einstellungen
	// ========================================================================
	usersForm := tview.NewForm()

	AddPasswordToForm(usersForm, "Administrator-Passwort", m.RootPassword, func(text string) {
		m.RootPassword = text
	}, func(valid bool) {
		dataOk = valid
	})

	usersForm.AddInputField("Benutzername", m.Username, 0, nil, func(text string) {
		m.Username = text
	}).
		AddInputField("Vollständiger Name", m.UserFullName, 0, nil, func(text string) {
			m.UserFullName = text
		})

	AddPasswordToForm(usersForm, "Benutzer-Passwort", m.UserPassword, func(text string) {
		m.UserPassword = text
	}, func(valid bool) {
		dataOk = valid
	})

	// ========================================================================
	// FORMULAR 3: System-Konfiguration
	// ========================================================================
	configForm := tview.NewForm().
		AddInputField("Computername", m.Hostname, 0, nil, func(text string) {
			m.Hostname = text
		}).
		AddDropDown("Zeitzone", model.Timezones, model.GetTimeZoneIndex(m.Timezone), func(option string, _ int) {
			m.Timezone = option
		}).
		AddInputField("Auslagerungsspeicher (GB)", m.SwapSize, 0, func(textToCheck string, lastChar rune) bool {
			_, err := strconv.Atoi(textToCheck)
			return err == nil
		}, func(text string) {
			m.SwapSize = text
		}).
		AddCheckbox("NVIDIA-Treiber installieren", m.NvidiaPackage == "nvidia-driver", func(checked bool) {
			if checked {
				m.NvidiaPackage = "nvidia-driver"
			} else {
				m.NvidiaPackage = ""
			}
		}).
		AddCheckbox("Flathub aktivieren", m.EnableFlathub == "true", func(checked bool) {
			if checked {
				m.EnableFlathub = "true"
			} else {
				m.EnableFlathub = "false"
			}
		}).
		AddCheckbox("Debian-Umfrage (Popcon)", m.EnablePopcon == "true", func(checked bool) {
			if checked {
				m.EnablePopcon = "true"
			} else {
				m.EnablePopcon = "false"
			}
		})

	// ========================================================================
	// FORMULAR 4: SecureBoot / MOK
	// ========================================================================
	secureBootForm := tview.NewForm().
		AddCheckbox("MOK-signiertes UKI aktivieren", m.EnableMokUki == "true", func(checked bool) {
			if checked {
				m.EnableMokUki = "true"
			} else {
				m.EnableMokUki = "false"
			}
		})

	AddPasswordToForm(secureBootForm, "MOK-Passwort", m.MokPassword, func(text string) {
		m.MokPassword = text
	}, func(valid bool) {
		dataOk = valid
	})

	// ========================================================================
	// FORMULAR 5: Installation starten
	// ========================================================================
	processingForm := tview.NewForm().
		AddButton("Installieren - FESTPLATTE ÜBERSCHREIBEN", func() {
			if !dataOk {
				Log(logView, "Fehler: Eingaben unvollständig oder fehlerhaft")
				return
			}
			err := StartInstallation(&m, baseUrl, logView)
			if err != nil {
				Log(logView, "Fehler beim Starten der Installation: %v", err)
			}
		}).
		AddButton("Stoppen", func() {
			err := Stop(baseUrl)
			if err != nil {
				Log(logView, "Fehler beim Stoppen: %v", err)
			}
		})

	// WebSocket-Verbindung starten
	ProcessOutput(baseUrl, logView)

	// ========================================================================
	// WIZARD zusammenbauen
	// ========================================================================
	wizard := NewWizard()
	wizard.AddForm("Gerät", diskForm).
		AddForm("Benutzer", usersForm).
		AddForm("Konfiguration", configForm).
		AddForm("SecureBoot", secureBootForm).
		AddPage("Installation", processingForm, tview.NewFlex().
			SetDirection(tview.FlexRow).
			AddItem(tview.NewTextView().
				SetText(" Installation"), 3, 0, false).
			AddItem(processingForm, 3, 0, true).
			AddItem(logView, 0, 100, false))

	// ========================================================================
	// HAUPTFENSTER
	// ========================================================================
	mainFlex := tview.NewFlex().
		SetDirection(tview.FlexRow).
		AddItem(wizard.MakePages(), 0, 100, true).
		AddItem(wizard.Footer, 1, 0, false)

	mainFlex.SetBorder(true).
		SetTitle(" MCI Coaching OS Installer ").
		SetTitleColor(mciBlueColour).
		SetTitleAlign(tview.AlignCenter)

	app.SetInputCapture(wizard.InputCapture)

	// Systemd benachrichtigen
	_ = systemd.NotifyReady()

	// TUI starten
	if err := app.SetRoot(mainFlex, true).EnableMouse(true).SetFocus(mainFlex).Run(); err != nil {
		slog.Error("TUI konnte nicht gestartet werden", "error", err)
		return fmt.Errorf("TUI-Fehler: %w", err)
	}

	return nil
}
