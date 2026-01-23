#!/usr/bin/env python3
# =============================================================================
# MCI Coaching OS - Python Lerneinheit
# Beispiel 6: Funktionen
# =============================================================================
#
# Funktionen sind wiederverwendbare Code-Blöcke. Einmal schreiben,
# überall verwenden!
#
# Ausführen:
#   python3 06_funktionen.py
#
# =============================================================================

print("=== Funktionen in Python ===\n")

# --- EINFACHE FUNKTION ---

def begruessung():
    """Gibt eine Begrüßung aus."""
    print("Hallo! Willkommen bei MCI Coaching OS!")
    print("Viel Spaß beim Lernen!\n")

# Funktion aufrufen
begruessung()

# --- FUNKTION MIT PARAMETER ---

def begruesse_person(name):
    """Begrüßt eine bestimmte Person."""
    print(f"Hallo {name}! Schön dich zu sehen!")

begruesse_person("Max")
begruesse_person("Anna")
print()

# --- FUNKTION MIT RÜCKGABEWERT ---

def quadrat(zahl):
    """Berechnet das Quadrat einer Zahl."""
    return zahl * zahl

ergebnis = quadrat(5)
print(f"5 zum Quadrat ist {ergebnis}")
print(f"8 zum Quadrat ist {quadrat(8)}")
print()

# --- FUNKTION MIT MEHREREN PARAMETERN ---

def addiere(a, b):
    """Addiert zwei Zahlen."""
    return a + b

def multipliziere(a, b):
    """Multipliziert zwei Zahlen."""
    return a * b

print(f"3 + 5 = {addiere(3, 5)}")
print(f"4 * 7 = {multipliziere(4, 7)}")
print()

# --- FUNKTION MIT STANDARDWERTEN ---

def berechne_preis(grundpreis, rabatt=0, mwst=19):
    """
    Berechnet den Endpreis mit optionalem Rabatt und MwSt.

    Parameter:
        grundpreis: Preis ohne MwSt
        rabatt: Rabatt in Prozent (Standard: 0)
        mwst: Mehrwertsteuer in Prozent (Standard: 19)
    """
    preis_nach_rabatt = grundpreis * (1 - rabatt / 100)
    endpreis = preis_nach_rabatt * (1 + mwst / 100)
    return round(endpreis, 2)

print("Preisberechnung:")
print(f"  100€ ohne Rabatt: {berechne_preis(100)}€")
print(f"  100€ mit 10% Rabatt: {berechne_preis(100, 10)}€")
print(f"  100€ mit 20% Rabatt und 7% MwSt: {berechne_preis(100, 20, 7)}€")
print()

# --- PRAKTISCHES BEISPIEL: NOTENRECHNER ---

def berechne_durchschnitt(noten):
    """Berechnet den Durchschnitt einer Notenliste."""
    if len(noten) == 0:
        return 0
    summe = sum(noten)  # sum() ist eine eingebaute Funktion
    durchschnitt = summe / len(noten)
    return round(durchschnitt, 2)

def note_zu_text(note):
    """Wandelt eine numerische Note in Text um."""
    if note <= 1.5:
        return "Sehr gut"
    elif note <= 2.5:
        return "Gut"
    elif note <= 3.5:
        return "Befriedigend"
    elif note <= 4.0:
        return "Ausreichend"
    else:
        return "Nicht bestanden"

# Anwendung
meine_noten = [2, 1, 3, 2, 1, 2]
schnitt = berechne_durchschnitt(meine_noten)
bewertung = note_zu_text(schnitt)

print("Notenübersicht:")
print(f"  Noten: {meine_noten}")
print(f"  Durchschnitt: {schnitt}")
print(f"  Bewertung: {bewertung}")

# =============================================================================
# ÜBUNG: Schreibe eine Funktion "ist_primzahl(n)", die prüft, ob eine Zahl
#        eine Primzahl ist. Primzahlen sind nur durch 1 und sich selbst
#        teilbar (z.B. 2, 3, 5, 7, 11, 13...).
# =============================================================================
