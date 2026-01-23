#!/usr/bin/env python3
# =============================================================================
# MCI Coaching OS - Python Lerneinheit
# Beispiel 2: Variablen und Datentypen
# =============================================================================
#
# Variablen sind wie beschriftete Boxen, in denen du Werte speichern kannst.
#
# Ausführen:
#   python3 02_variablen.py
#
# =============================================================================

# --- ZAHLEN (Integers und Floats) ---

# Ganze Zahlen (Integer)
alter = 15
punkte = 100

# Kommazahlen (Float)
temperatur = 21.5
preis = 9.99

print("=== Zahlen ===")
print(f"Alter: {alter} Jahre")
print(f"Punkte: {punkte}")
print(f"Temperatur: {temperatur}°C")
print(f"Preis: {preis} Euro")

# --- TEXT (Strings) ---

# Text wird in Anführungszeichen geschrieben
vorname = "Max"
nachname = "Mustermann"
schule = "MCI Schule"

print("\n=== Text (Strings) ===")
print(f"Name: {vorname} {nachname}")
print(f"Schule: {schule}")

# Strings können verbunden werden (Konkatenation)
voller_name = vorname + " " + nachname
print(f"Voller Name: {voller_name}")

# --- WAHRHEITSWERTE (Booleans) ---

# Nur zwei mögliche Werte: True (wahr) oder False (falsch)
ist_online = True
hat_bestanden = False

print("\n=== Wahrheitswerte ===")
print(f"Online: {ist_online}")
print(f"Bestanden: {hat_bestanden}")

# --- LISTEN ---

# Listen speichern mehrere Werte
lieblingsfaecher = ["Informatik", "Mathe", "Physik"]
noten = [1, 2, 1, 3, 2]

print("\n=== Listen ===")
print(f"Lieblingsfächer: {lieblingsfaecher}")
print(f"Noten: {noten}")
print(f"Erstes Fach: {lieblingsfaecher[0]}")  # Index beginnt bei 0!
print(f"Anzahl Noten: {len(noten)}")

# --- RECHNEN MIT VARIABLEN ---

print("\n=== Rechnen ===")
a = 10
b = 3

print(f"a = {a}, b = {b}")
print(f"Addition: {a} + {b} = {a + b}")
print(f"Subtraktion: {a} - {b} = {a - b}")
print(f"Multiplikation: {a} * {b} = {a * b}")
print(f"Division: {a} / {b} = {a / b:.2f}")  # .2f = 2 Nachkommastellen
print(f"Ganzzahlige Division: {a} // {b} = {a // b}")
print(f"Rest (Modulo): {a} % {b} = {a % b}")
print(f"Potenz: {a} ** {b} = {a ** b}")

# =============================================================================
# ÜBUNG: Erstelle Variablen für dich selbst:
#        - dein_name (String)
#        - dein_alter (Integer)
#        - deine_groesse (Float, in Metern)
#        - deine_hobbys (Liste)
#        Gib alles mit print() aus!
# =============================================================================
