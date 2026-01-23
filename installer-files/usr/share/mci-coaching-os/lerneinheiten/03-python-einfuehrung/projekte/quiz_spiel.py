#!/usr/bin/env python3
# =============================================================================
# MCI Coaching OS - Python Projekt
# Quiz-Spiel: Teste dein Wissen!
# =============================================================================
#
# Ein interaktives Quiz-Spiel, das verschiedene Python-Konzepte verwendet:
# - Listen und Dictionaries
# - Schleifen und Bedingungen
# - Funktionen
# - Benutzereingaben
#
# Ausführen:
#   python3 quiz_spiel.py
#
# =============================================================================

import random

# --- QUIZ-FRAGEN ---
# Jede Frage ist ein Dictionary mit: frage, optionen, antwort (Index)

fragen = [
    {
        "frage": "Was ist die Hauptstadt von Deutschland?",
        "optionen": ["München", "Berlin", "Hamburg", "Frankfurt"],
        "antwort": 1  # Index von "Berlin"
    },
    {
        "frage": "Welche Programmiersprache lernst du gerade?",
        "optionen": ["Java", "Python", "C++", "JavaScript"],
        "antwort": 1
    },
    {
        "frage": "Was ergibt 7 * 8?",
        "optionen": ["54", "56", "58", "64"],
        "antwort": 1
    },
    {
        "frage": "Welches Betriebssystem basiert auf Linux?",
        "optionen": ["Windows", "macOS", "MCI Coaching OS", "MS-DOS"],
        "antwort": 2
    },
    {
        "frage": "Was bedeutet 'Open Source'?",
        "optionen": [
            "Software ist kostenlos",
            "Quellcode ist öffentlich zugänglich",
            "Software ist von Microsoft",
            "Software läuft im Browser"
        ],
        "antwort": 1
    },
    {
        "frage": "Wie viele Bits hat ein Byte?",
        "optionen": ["4", "8", "16", "32"],
        "antwort": 1
    },
    {
        "frage": "Was macht die print()-Funktion in Python?",
        "optionen": [
            "Druckt auf Papier",
            "Gibt Text auf dem Bildschirm aus",
            "Speichert eine Datei",
            "Beendet das Programm"
        ],
        "antwort": 1
    },
    {
        "frage": "Welches Symbol startet einen Kommentar in Python?",
        "optionen": ["//", "#", "/*", "--"],
        "antwort": 1
    }
]


def zeige_willkommen():
    """Zeigt den Willkommensbildschirm."""
    print("=" * 50)
    print("       WILLKOMMEN ZUM MCI QUIZ-SPIEL!")
    print("=" * 50)
    print("\nTeste dein Wissen in verschiedenen Bereichen.")
    print("Wähle die richtige Antwort (1-4).\n")
    input("Drücke Enter um zu starten...")
    print()


def stelle_frage(frage_dict, nummer):
    """
    Stellt eine Frage und gibt zurück, ob richtig geantwortet wurde.

    Parameter:
        frage_dict: Dictionary mit Frage, Optionen und Antwort
        nummer: Fragennummer für die Anzeige

    Rückgabe:
        True wenn richtig, False wenn falsch
    """
    print(f"Frage {nummer}:")
    print(f"  {frage_dict['frage']}\n")

    # Optionen anzeigen
    for i, option in enumerate(frage_dict['optionen']):
        print(f"  {i + 1}. {option}")

    # Antwort einlesen
    while True:
        try:
            antwort = int(input("\nDeine Antwort (1-4): "))
            if 1 <= antwort <= 4:
                break
            else:
                print("Bitte gib eine Zahl zwischen 1 und 4 ein!")
        except ValueError:
            print("Das ist keine gültige Zahl!")

    # Antwort prüfen
    richtige_antwort = frage_dict['antwort']
    if antwort - 1 == richtige_antwort:  # -1 weil Index bei 0 beginnt
        print("✓ Richtig!\n")
        return True
    else:
        richtig = frage_dict['optionen'][richtige_antwort]
        print(f"✗ Leider falsch! Die richtige Antwort war: {richtig}\n")
        return False


def zeige_ergebnis(punkte, gesamt):
    """Zeigt das Endergebnis."""
    prozent = (punkte / gesamt) * 100

    print("=" * 50)
    print("           QUIZ BEENDET!")
    print("=" * 50)
    print(f"\nDein Ergebnis: {punkte} von {gesamt} Fragen richtig")
    print(f"Das sind {prozent:.0f}%\n")

    # Bewertung
    if prozent >= 90:
        print("🏆 Ausgezeichnet! Du bist ein Experte!")
    elif prozent >= 70:
        print("🌟 Sehr gut! Das war toll!")
    elif prozent >= 50:
        print("👍 Gut gemacht! Weiter üben!")
    else:
        print("💪 Nicht aufgeben! Versuch es noch einmal!")


def spiele_quiz():
    """Hauptfunktion des Quiz-Spiels."""
    zeige_willkommen()

    # Fragen mischen für Abwechslung
    gemischte_fragen = random.sample(fragen, len(fragen))

    punkte = 0

    # Fragen durchgehen
    for i, frage in enumerate(gemischte_fragen, 1):
        if stelle_frage(frage, i):
            punkte += 1

        # Pause zwischen Fragen
        if i < len(gemischte_fragen):
            input("Enter für nächste Frage...")
            print("-" * 40)
            print()

    zeige_ergebnis(punkte, len(fragen))


def main():
    """Hauptprogramm mit Spielschleife."""
    while True:
        spiele_quiz()

        # Nochmal spielen?
        print()
        nochmal = input("Möchtest du noch einmal spielen? (ja/nein): ").lower()
        if nochmal not in ["ja", "j", "yes", "y"]:
            print("\nDanke fürs Spielen! Bis zum nächsten Mal! 👋")
            break
        print("\n" + "=" * 50 + "\n")


# Programm starten
if __name__ == "__main__":
    main()

# =============================================================================
# ERWEITERUNGSIDEEN:
# - Füge eigene Fragen hinzu
# - Speichere Highscores in einer Datei
# - Füge Kategorien hinzu (Informatik, Mathe, Allgemeinwissen)
# - Füge einen Timer pro Frage hinzu
# =============================================================================
