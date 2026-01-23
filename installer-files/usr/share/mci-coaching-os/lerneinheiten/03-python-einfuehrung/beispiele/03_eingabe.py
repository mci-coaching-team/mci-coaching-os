#!/usr/bin/env python3
# =============================================================================
# MCI Coaching OS - Python Lerneinheit
# Beispiel 3: Benutzereingaben
# =============================================================================
#
# Mit input() kannst du den Benutzer nach Eingaben fragen.
#
# Ausführen:
#   python3 03_eingabe.py
#
# =============================================================================

print("=== Willkommen zum Eingabe-Programm ===\n")

# --- TEXTEINGABE ---

# input() wartet auf eine Eingabe und gibt sie als String zurück
name = input("Wie heißt du? ")
print(f"Hallo {name}! Schön dich kennenzulernen.\n")

# --- ZAHLENEINGABE ---

# Achtung: input() gibt immer einen String zurück!
# Für Berechnungen müssen wir in eine Zahl umwandeln

alter_text = input("Wie alt bist du? ")
alter = int(alter_text)  # int() wandelt Text in ganze Zahl um

# Oder kürzer in einer Zeile:
# alter = int(input("Wie alt bist du? "))

print(f"In 10 Jahren bist du {alter + 10} Jahre alt.\n")

# --- KOMMAZAHLEN EINGEBEN ---

groesse = float(input("Wie groß bist du (in m, z.B. 1.75)? "))
print(f"Du bist {groesse * 100:.0f} cm groß.\n")

# --- MEHRERE EINGABEN ---

print("Lass uns rechnen!")
zahl1 = float(input("Erste Zahl: "))
zahl2 = float(input("Zweite Zahl: "))

print(f"\nErgebnisse:")
print(f"  {zahl1} + {zahl2} = {zahl1 + zahl2}")
print(f"  {zahl1} - {zahl2} = {zahl1 - zahl2}")
print(f"  {zahl1} * {zahl2} = {zahl1 * zahl2}")

if zahl2 != 0:
    print(f"  {zahl1} / {zahl2} = {zahl1 / zahl2:.2f}")
else:
    print("  Division durch 0 ist nicht möglich!")

# =============================================================================
# ÜBUNG: Schreibe ein Programm, das nach deinem Geburtsjahr fragt
#        und dann berechnet, wie alt du in einem bestimmten Jahr sein wirst.
# =============================================================================
