// Package api enthält den HTTP-Server und die REST-API-Handler.
package api

/*
============================================================================
MCI COACHING OS - RingBuffer Tests
============================================================================
Tests für die RingBuffer-Implementierung.

Copyright (C) 2026 Meik Cierpka
Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was testen wir hier?
============================================================================
Diese Tests prüfen verschiedene Szenarien:
1. Einfaches Schreiben ohne Umbruch
2. Schreiben mit Umbruch (wenn der Puffer voll wird)
3. Schreiben von mehr Daten als der Puffer fasst
4. Thread-Sicherheit bei parallelem Zugriff
5. Reset-Funktion
============================================================================
*/

import (
	"strings"
	"sync"
	"testing"
)

func TestRingBuffer_SimpleWrite(t *testing.T) {
	rb := NewRingBuffer(10)

	n, err := rb.Write([]byte("hello"))
	if err != nil {
		t.Fatalf("Write failed: %v", err)
	}
	if n != 5 {
		t.Errorf("Write returned %d, expected 5", n)
	}

	result := rb.String()
	if result != "hello" {
		t.Errorf("String() = %q, expected %q", result, "hello")
	}
}

func TestRingBuffer_FillExactly(t *testing.T) {
	rb := NewRingBuffer(5)

	rb.Write([]byte("abcde"))

	result := rb.String()
	if result != "abcde" {
		t.Errorf("String() = %q, expected %q", result, "abcde")
	}

	if rb.Len() != 5 {
		t.Errorf("Len() = %d, expected 5", rb.Len())
	}
}

func TestRingBuffer_Wrap(t *testing.T) {
	rb := NewRingBuffer(5)

	// Fülle den Puffer
	rb.Write([]byte("abc"))
	rb.Write([]byte("de"))
	// Puffer ist jetzt voll: "abcde"

	// Schreibe mehr - sollte umbrechen
	rb.Write([]byte("fg"))
	// Erwartet: "cdefg" (ab und cd werden überschrieben)

	result := rb.String()
	if result != "cdefg" {
		t.Errorf("String() = %q, expected %q", result, "cdefg")
	}

	if !rb.IsFull() {
		t.Error("IsFull() should be true after wrap")
	}
}

func TestRingBuffer_LargeWrite(t *testing.T) {
	rb := NewRingBuffer(5)

	// Schreibe mehr als der Puffer fasst
	rb.Write([]byte("abcdefghij"))

	// Nur die letzten 5 Bytes sollten bleiben
	result := rb.String()
	if result != "fghij" {
		t.Errorf("String() = %q, expected %q", result, "fghij")
	}
}

func TestRingBuffer_Reset(t *testing.T) {
	rb := NewRingBuffer(10)

	rb.Write([]byte("hello"))
	rb.Reset()

	if rb.Len() != 0 {
		t.Errorf("Len() = %d after Reset, expected 0", rb.Len())
	}

	if rb.IsFull() {
		t.Error("IsFull() should be false after Reset")
	}

	result := rb.String()
	if result != "" {
		t.Errorf("String() = %q after Reset, expected empty", result)
	}
}

func TestRingBuffer_Bytes(t *testing.T) {
	rb := NewRingBuffer(10)

	data := []byte("hello")
	rb.Write(data)

	result := rb.Bytes()
	if string(result) != "hello" {
		t.Errorf("Bytes() = %q, expected %q", result, "hello")
	}

	// Änderungen am Ergebnis sollten den Puffer nicht beeinflussen
	result[0] = 'X'
	if rb.String() == "Xello" {
		t.Error("Bytes() should return a copy, not a reference")
	}
}

func TestRingBuffer_Cap(t *testing.T) {
	rb := NewRingBuffer(100)

	if rb.Cap() != 100 {
		t.Errorf("Cap() = %d, expected 100", rb.Cap())
	}
}

func TestRingBuffer_IOWriter(t *testing.T) {
	rb := NewRingBuffer(100)

	// Verwende als io.Writer
	message := "Test message"
	n, err := rb.Write([]byte(message))

	if err != nil {
		t.Fatalf("Write failed: %v", err)
	}
	if n != len(message) {
		t.Errorf("Write returned %d, expected %d", n, len(message))
	}
}

func TestRingBuffer_ConcurrentWrites(t *testing.T) {
	rb := NewRingBuffer(1000)
	var wg sync.WaitGroup
	numGoroutines := 100
	bytesPerGoroutine := 10

	for i := 0; i < numGoroutines; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			data := strings.Repeat("x", bytesPerGoroutine)
			rb.Write([]byte(data))
		}()
	}

	wg.Wait()

	// Sollte nicht abstürzen - Thread-Sicherheit testen
	_ = rb.String()
	_ = rb.Len()
}

func TestRingBuffer_MultipleSmallWrites(t *testing.T) {
	rb := NewRingBuffer(10)

	// Viele kleine Schreibvorgänge
	for i := 0; i < 20; i++ {
		rb.Write([]byte{'a' + byte(i%26)})
	}

	result := rb.String()
	if len(result) != 10 {
		t.Errorf("Len after wrapping = %d, expected 10", len(result))
	}

	// Sollte die letzten 10 Buchstaben enthalten (k-t)
	expected := "klmnopqrst"
	if result != expected {
		t.Errorf("String() = %q, expected %q", result, expected)
	}
}

// ============================================================================
// BENCHMARKS
// ============================================================================

func BenchmarkRingBuffer_Write(b *testing.B) {
	rb := NewRingBuffer(1024 * 1024) // 1 MB
	data := []byte(strings.Repeat("x", 1000))

	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		rb.Write(data)
	}
}

func BenchmarkRingBuffer_String(b *testing.B) {
	rb := NewRingBuffer(1024 * 1024)
	rb.Write([]byte(strings.Repeat("x", 1024*1024)))

	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		_ = rb.String()
	}
}
