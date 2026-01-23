#!/usr/bin/env python3
# =============================================================================
# MCI Coaching OS - Python Lerneinheit
# Beispiel 5: Schleifen (for und while)
# =============================================================================
#
# Schleifen wiederholen Code mehrfach - das spart viel Tipparbeit!
#
# Ausführen:
#   python3 05_schleifen.py
#
# =============================================================================

print("=== FOR-Schleifen ===\n")

# --- DURCH EINE LISTE ITERIEREN ---

farben = ["Rot", "Grün", "Blau", "Gelb"]

print("Meine Lieblingsfarben:")
for farbe in farben:
    print(f"  - {farbe}")

print()

# --- RANGE() FÜR ZAHLENFOLGEN ---

# range(5) erzeugt: 0, 1, 2, 3, 4
print("Zahlen von 0 bis 4:")
for i in range(5):
    print(f"  {i}")

print()

# range(start, stop) - von start bis stop-1
print("Zahlen von 1 bis 5:")
for i in range(1, 6):
    print(f"  {i}")

print()

# range(start, stop, step) - mit Schrittweite
print("Gerade Zahlen von 2 bis 10:")
for i in range(2, 11, 2):
    print(f"  {i}")

print()

# --- PRAKTISCHES BEISPIEL: EINMALEINS ---

zahl = int(input("Für welche Zahl möchtest du das Einmaleins sehen? "))

print(f"\nEinmaleins von {zahl}:")
for i in range(1, 11):
    ergebnis = zahl * i
    print(f"  {zahl} x {i} = {ergebnis}")

print()

# --- WHILE-SCHLEIFE ---

print("=== WHILE-Schleifen ===\n")

# While wiederholt, solange eine Bedingung wahr ist
print("Countdown:")
zaehler = 5
while zaehler > 0:
    print(f"  {zaehler}...")
    zaehler -= 1  # zaehler = zaehler - 1
print("  Start!")

print()

# --- SCHLEIFE MIT ABBRUCH (break) ---

print("Ratespiel - Errate die Zahl (1-10)!")
geheime_zahl = 7
versuche = 0

while True:  # Endlosschleife
    tipp = int(input("Dein Tipp: "))
    versuche += 1

    if tipp == geheime_zahl:
        print(f"Richtig! Du hast es in {versuche} Versuchen geschafft!")
        break  # Schleife beenden
    elif tipp < geheime_zahl:
        print("Zu niedrig!")
    else:
        print("Zu hoch!")

print()

# --- SCHLEIFE MIT ÜBERSPRINGEN (continue) ---

print("Zahlen von 1-10 (ohne 5):")
for i in range(1, 11):
    if i == 5:
        continue  # Rest überspringen, nächste Iteration
    print(f"  {i}")

# =============================================================================
# ÜBUNG: Schreibe ein Programm, das alle Zahlen von 1 bis 100 addiert.
#        (Tipp: Summe = 0, dann in Schleife addieren)
#        Das Ergebnis sollte 5050 sein!
# =============================================================================
