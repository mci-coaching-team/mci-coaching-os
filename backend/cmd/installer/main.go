// Package main ist der Einstiegspunkt für das MCI Coaching OS Backend.
package main

/*
============================================================================
MCI COACHING OS - Hauptprogramm
============================================================================
Dies ist der Einstiegspunkt für das MCI Coaching OS Backend.

Das Programm kann in zwei Modi gestartet werden:
  - backend: Startet den HTTP-Server für die Web-Oberfläche
  - tui: Startet die Terminal-Oberfläche (Text User Interface)

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
Siehe <https://www.gnu.org/licenses/> für Details.

============================================================================
FÜR SCHÜLER: Was ist dieses Programm?
============================================================================
Das MCI Coaching OS Backend ist ein Server, der:
  1. Die Weboberfläche bereitstellt (HTML/CSS/JavaScript)
  2. Befehle vom Browser entgegennimmt
  3. Das Installationsskript (installer.sh) ausführt
  4. Log-Ausgaben live an den Browser sendet

Es gibt zwei Benutzeroberflächen:
  - Web-GUI: Im Browser unter http://localhost:5000
  - TUI: Im Terminal (für Server ohne Grafik)

Wichtige Go-Konzepte in dieser Datei:
  - flag: Verarbeitung von Kommandozeilenargumenten
  - switch: Verzweigung basierend auf dem Unterbefehl
============================================================================
*/

import (
	"errors"
	"flag"
	"fmt"
	"os"

	"github.com/r0b0/debian-installer/backend/internal/api"
	"github.com/r0b0/debian-installer/backend/internal/tui"
)

func main() {
	// ========================================================================
	// KOMMANDOZEILEN-ARGUMENTE DEFINIEREN
	// ========================================================================

	// FlagSet für TUI-Modus
	tuiCmd := flag.NewFlagSet("tui", flag.ExitOnError)
	tuiBaseUrlString := tuiCmd.String("baseUrl", "http://localhost:5000",
		"Basis-URL des Backend-Servers")

	// FlagSet für Backend-Modus
	backendCmd := flag.NewFlagSet("backend", flag.ExitOnError)
	backendPort := backendCmd.Int("listenPort", 5000,
		"TCP-Port für den Webserver")
	backendStatic := backendCmd.String("staticHtmlFolder",
		"/var/www/html/opinionated-debian-installer/",
		"Ordner mit statischen HTML-Dateien")

	// ========================================================================
	// UNTERBEFEHL AUSWERTEN
	// ========================================================================
	if len(os.Args) < 2 {
		printUsage()
		os.Exit(1)
	}

	switch os.Args[1] {
	case "tui":
		// Terminal-Oberfläche starten
		err := tuiCmd.Parse(os.Args[2:])
		if errors.Is(err, flag.ErrHelp) {
			flag.Usage()
			os.Exit(0)
		}
		if err := tui.Run(tuiBaseUrlString); err != nil {
			fmt.Fprintf(os.Stderr, "TUI-Fehler: %v\n", err)
			os.Exit(2)
		}

	case "backend":
		// HTTP-Server starten
		err := backendCmd.Parse(os.Args[2:])
		if errors.Is(err, flag.ErrHelp) {
			flag.Usage()
			os.Exit(0)
		}
		ctx := api.NewContext()
		ctx.Start(*backendPort, *backendStatic)

	default:
		fmt.Printf("Unbekannter Unterbefehl: %s\n", os.Args[1])
		printUsage()
		os.Exit(3)
	}
}

// printUsage zeigt die Verwendungshinweise an
func printUsage() {
	fmt.Println("MCI Coaching OS Installer")
	fmt.Println("")
	fmt.Println("Verwendung: opinionated-installer <tui|backend>")
	fmt.Println("")
	fmt.Println("Unterbefehle:")
	fmt.Println("  backend  Startet den HTTP-Server für die Web-Oberfläche")
	fmt.Println("  tui      Startet die Terminal-Oberfläche")
}
