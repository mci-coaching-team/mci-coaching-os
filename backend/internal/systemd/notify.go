// Package systemd enthält Funktionen für die Integration mit systemd.
package systemd

/*
============================================================================
MCI COACHING OS - Systemd-Integration
============================================================================
Diese Datei enthält Funktionen für die Kommunikation mit systemd.

Copyright (C) 2025 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
Siehe <https://www.gnu.org/licenses/> für Details.

============================================================================
FÜR SCHÜLER: Was ist systemd?
============================================================================
systemd ist der "Service-Manager" von Linux. Er startet und überwacht
Programme, die im Hintergrund laufen (Dienste/Services).

Wenn wir systemd sagen "READY=1", weiß es, dass unser Programm
erfolgreich gestartet ist und bereit ist, Anfragen zu verarbeiten.
============================================================================
*/

import (
	"net"
	"os"
)

// NotifyReady benachrichtigt systemd, dass der Service bereit ist.
// Dies wird verwendet, damit systemd weiß, wann der Service vollständig
// initialisiert ist und Anfragen annehmen kann.
//
// Rückgabe: nil wenn erfolgreich oder nicht unter systemd, sonst Fehler
func NotifyReady() error {
	// NOTIFY_SOCKET wird von systemd gesetzt wenn Type=notify verwendet wird
	socketName := os.Getenv("NOTIFY_SOCKET")
	if socketName == "" {
		// Nicht von systemd gestartet - nichts zu tun
		return nil
	}

	// Unix-Socket-Adresse für die Kommunikation mit systemd
	systemdSocket := &net.UnixAddr{
		Name: socketName,
		Net:  "unixgram",
	}

	// Nachricht an systemd: "Wir sind bereit!"
	message := "READY=1"

	// Verbindung zum Socket herstellen
	conn, err := net.DialUnix(systemdSocket.Net, nil, systemdSocket)
	if err != nil {
		return err
	}
	defer conn.Close()

	// Nachricht senden
	if _, err = conn.Write([]byte(message)); err != nil {
		return err
	}

	return nil
}
