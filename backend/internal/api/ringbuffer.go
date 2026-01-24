// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - RingBuffer für Log-Ausgabe
============================================================================
Ein RingBuffer (Ringpuffer) speichert nur die letzten N Bytes und
überschreibt ältere Daten automatisch.

Copyright (C) 2026 Meik Cierpka
Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was ist ein RingBuffer?
============================================================================
Stell dir einen Ringpuffer wie ein Förderband vor:

    Neue Daten → [ A | B | C | D | E ] → Alte Daten fallen raus

Der Puffer hat eine feste Größe (z.B. 1 MB). Wenn er voll ist,
werden die ältesten Daten überschrieben. So wächst der Speicher
nie über die maximale Größe hinaus.

Vorteile:
  - Konstanter Speicherverbrauch
  - Keine "Out of Memory" Fehler bei langen Installationen
  - Schnelle Schreib- und Leseoperationen

Nachteile:
  - Ältere Log-Einträge gehen verloren
  - Für vollständige Logs: Separates Log-File verwenden
============================================================================
*/

import (
	"sync"
)

// RingBuffer implementiert einen thread-sicheren Ringpuffer für Bytes
type RingBuffer struct {
	mu       sync.RWMutex // Thread-Sicherheit
	buffer   []byte       // Datenspeicher
	size     int          // Maximale Größe
	writePos int          // Aktuelle Schreibposition
	wrapped  bool         // Wurde der Puffer bereits umgebrochen?
}

// NewRingBuffer erstellt einen neuen RingBuffer mit der angegebenen Größe
// Argumente: size = Maximale Größe in Bytes (z.B. 1024*1024 für 1 MB)
func NewRingBuffer(size int) *RingBuffer {
	return &RingBuffer{
		buffer:   make([]byte, size),
		size:     size,
		writePos: 0,
		wrapped:  false,
	}
}

// Write fügt Daten zum RingBuffer hinzu (implementiert io.Writer)
// Überschreibt alte Daten wenn der Puffer voll ist
func (rb *RingBuffer) Write(p []byte) (n int, err error) {
	rb.mu.Lock()
	defer rb.mu.Unlock()

	n = len(p)

	// Fall 1: Daten passen in den verbleibenden Platz
	if rb.writePos+n <= rb.size {
		copy(rb.buffer[rb.writePos:], p)
		rb.writePos += n
		return n, nil
	}

	// Fall 2: Daten passen nicht mehr, müssen umbrechen
	rb.wrapped = true

	// Erster Teil: Bis zum Ende des Puffers
	firstPart := rb.size - rb.writePos
	copy(rb.buffer[rb.writePos:], p[:firstPart])

	// Zweiter Teil: Ab dem Anfang des Puffers
	remaining := n - firstPart
	if remaining >= rb.size {
		// Wenn die neuen Daten größer als der Puffer sind,
		// nur die letzten rb.size Bytes behalten
		copy(rb.buffer, p[n-rb.size:])
		rb.writePos = 0
	} else {
		copy(rb.buffer, p[firstPart:])
		rb.writePos = remaining
	}

	return n, nil
}

// String gibt den Inhalt des RingBuffers als String zurück
// Die Daten werden in der korrekten Reihenfolge zurückgegeben
func (rb *RingBuffer) String() string {
	rb.mu.RLock()
	defer rb.mu.RUnlock()

	if !rb.wrapped {
		// Kein Umbruch: Einfach vom Anfang bis zur Schreibposition
		return string(rb.buffer[:rb.writePos])
	}

	// Mit Umbruch: Erst ab Schreibposition, dann von Anfang
	result := make([]byte, rb.size)
	copy(result, rb.buffer[rb.writePos:])
	copy(result[rb.size-rb.writePos:], rb.buffer[:rb.writePos])
	return string(result)
}

// Bytes gibt den Inhalt des RingBuffers als Byte-Slice zurück
func (rb *RingBuffer) Bytes() []byte {
	rb.mu.RLock()
	defer rb.mu.RUnlock()

	if !rb.wrapped {
		result := make([]byte, rb.writePos)
		copy(result, rb.buffer[:rb.writePos])
		return result
	}

	result := make([]byte, rb.size)
	copy(result, rb.buffer[rb.writePos:])
	copy(result[rb.size-rb.writePos:], rb.buffer[:rb.writePos])
	return result
}

// Len gibt die aktuelle Datenmenge im Puffer zurück
func (rb *RingBuffer) Len() int {
	rb.mu.RLock()
	defer rb.mu.RUnlock()

	if rb.wrapped {
		return rb.size
	}
	return rb.writePos
}

// Reset setzt den RingBuffer zurück
func (rb *RingBuffer) Reset() {
	rb.mu.Lock()
	defer rb.mu.Unlock()

	rb.writePos = 0
	rb.wrapped = false
	// Buffer mit Nullen füllen (optional, aber sicherer)
	for i := range rb.buffer {
		rb.buffer[i] = 0
	}
}

// Cap gibt die maximale Kapazität des Puffers zurück
func (rb *RingBuffer) Cap() int {
	return rb.size
}

// IsFull prüft ob der Puffer bereits umgebrochen hat
func (rb *RingBuffer) IsFull() bool {
	rb.mu.RLock()
	defer rb.mu.RUnlock()
	return rb.wrapped
}

// WriteString fügt einen String zum RingBuffer hinzu
// Kompatibilität mit bytes.Buffer und strings.Builder
func (rb *RingBuffer) WriteString(s string) (n int, err error) {
	return rb.Write([]byte(s))
}
