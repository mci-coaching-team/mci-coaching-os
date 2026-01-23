#!/usr/bin/env python3
# =============================================================================
# MCI Coaching OS - Python Lerneinheit
# Beispiel 4: Bedingungen (if/elif/else)
# =============================================================================
#
# Mit Bedingungen kann dein Programm Entscheidungen treffen.
#
# Ausführen:
#   python3 04_bedingungen.py
#
# =============================================================================

print("=== Bedingungen in Python ===\n")

# --- EINFACHE BEDINGUNG ---

alter = int(input("Wie alt bist du? "))

if alter >= 18:
    print("Du bist volljährig!")
else:
    print("Du bist noch minderjährig.")
    print(f"In {18 - alter} Jahren bist du volljährig.")

print()

# --- MEHRERE BEDINGUNGEN MIT ELIF ---

note = int(input("Welche Note hast du bekommen (1-6)? "))

if note == 1:
    print("Sehr gut! Ausgezeichnete Leistung!")
elif note == 2:
    print("Gut! Weiter so!")
elif note == 3:
    print("Befriedigend. Da geht noch mehr!")
elif note == 4:
    print("Ausreichend. Mehr üben!")
elif note == 5:
    print("Mangelhaft. Du brauchst Hilfe.")
elif note == 6:
    print("Ungenügend. Das wird besser!")
else:
    print("Das ist keine gültige Note (1-6)!")

print()

# --- VERGLEICHSOPERATOREN ---

print("=== Vergleichsoperatoren ===")
a = 10
b = 5

print(f"a = {a}, b = {b}")
print(f"a == b (gleich): {a == b}")
print(f"a != b (ungleich): {a != b}")
print(f"a > b (größer): {a > b}")
print(f"a < b (kleiner): {a < b}")
print(f"a >= b (größer gleich): {a >= b}")
print(f"a <= b (kleiner gleich): {a <= b}")

print()

# --- LOGISCHE OPERATOREN ---

print("=== Logische Operatoren ===")

benutzername = input("Benutzername: ")
passwort = input("Passwort: ")

# and = beide Bedingungen müssen wahr sein
if benutzername == "admin" and passwort == "geheim":
    print("Login erfolgreich!")
else:
    print("Falscher Benutzername oder Passwort!")

print()

# or = mindestens eine Bedingung muss wahr sein
tag = input("Welcher Tag ist heute (z.B. Montag)? ").lower()

if tag == "samstag" or tag == "sonntag":
    print("Es ist Wochenende! Zeit zum Entspannen.")
else:
    print("Es ist ein Werktag. Ab zur Schule!")

# not = kehrt die Bedingung um
ist_regen = input("Regnet es? (ja/nein) ").lower() == "ja"

if not ist_regen:
    print("Super, du kannst draußen spielen!")
else:
    print("Nimm einen Regenschirm mit!")

# =============================================================================
# ÜBUNG: Schreibe ein Programm, das nach einer Temperatur fragt und dann
#        passende Kleidungsempfehlungen gibt:
#        - unter 10°C: "Zieh eine dicke Jacke an!"
#        - 10-20°C: "Ein leichter Pullover reicht."
#        - über 20°C: "T-Shirt Wetter!"
# =============================================================================
