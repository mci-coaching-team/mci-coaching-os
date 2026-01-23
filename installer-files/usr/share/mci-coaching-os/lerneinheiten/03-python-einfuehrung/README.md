# Lerneinheit 3: Python-Einführung

## Lernziele

Nach dieser Einheit kannst du:
- Python starten und einfache Befehle ausführen
- Variablen und Datentypen verstehen
- Einfache Programme schreiben
- Benutzer-Eingaben verarbeiten

## Was ist Python?

**Python** ist eine der beliebtesten Programmiersprachen der Welt.
Sie ist:
- Einfach zu lernen (klare Syntax)
- Vielseitig einsetzbar (Web, KI, Wissenschaft, Automatisierung)
- Kostenlos und Open Source

### Warum Python?

```
┌────────────────────────────────────────────────────────┐
│  Anwendungen von Python                                 │
├────────────────────────────────────────────────────────┤
│  - Webentwicklung (Django, Flask)                      │
│  - Künstliche Intelligenz (TensorFlow, PyTorch)        │
│  - Datenanalyse (Pandas, NumPy)                        │
│  - Automatisierung (Skripte, Bots)                     │
│  - Spiele (Pygame)                                      │
│  - Wissenschaft (Jupyter, SciPy)                       │
└────────────────────────────────────────────────────────┘
```

## Python starten

Öffne ein Terminal und tippe:

```bash
python3
```

Du siehst dann:
```
Python 3.12.x (...)
>>>
```

Die `>>>` bedeutet: Python wartet auf deine Eingabe!

Zum Beenden: `exit()` oder `Ctrl+D`

## Erste Schritte: Der Taschenrechner

Python kann rechnen:

```python
>>> 2 + 3
5

>>> 10 - 4
6

>>> 5 * 7
35

>>> 20 / 4
5.0

>>> 2 ** 10    # 2 hoch 10
1024

>>> 17 // 5   # Ganzzahl-Division
3

>>> 17 % 5    # Rest (Modulo)
2
```

## Variablen

Variablen sind wie beschriftete Boxen, in denen du Werte speicherst:

```python
>>> name = "Max"
>>> alter = 15
>>> groesse = 1.75

>>> print(name)
Max

>>> print(f"Ich bin {name} und {alter} Jahre alt.")
Ich bin Max und 15 Jahre alt.
```

### Datentypen

| Typ | Beschreibung | Beispiel |
|-----|--------------|----------|
| `int` | Ganze Zahl | `42` |
| `float` | Dezimalzahl | `3.14` |
| `str` | Text (String) | `"Hallo"` |
| `bool` | Wahrheitswert | `True`, `False` |
| `list` | Liste | `[1, 2, 3]` |

```python
>>> type(42)
<class 'int'>

>>> type(3.14)
<class 'float'>

>>> type("Hallo")
<class 'str'>

>>> type(True)
<class 'bool'>
```

## Dein erstes Programm

Erstelle eine Datei `hallo.py`:

```bash
nano ~/uebungen/hallo.py
```

Schreibe hinein:

```python
# Mein erstes Python-Programm
# Zeilen mit # sind Kommentare - sie werden nicht ausgeführt

print("Hallo, Welt!")
print("Willkommen bei MCI Coaching OS!")
```

Speichern (`Ctrl+O`) und Beenden (`Ctrl+X`).

Ausführen:
```bash
python3 ~/uebungen/hallo.py
```

## Benutzereingaben

Mit `input()` kannst du den Benutzer etwas fragen:

```python
# eingabe.py

name = input("Wie heißt du? ")
print(f"Hallo {name}!")

alter = input("Wie alt bist du? ")
alter = int(alter)  # Text in Zahl umwandeln

naechstes_jahr = alter + 1
print(f"Nächstes Jahr bist du {naechstes_jahr}!")
```

## Bedingungen (if/else)

Programme können Entscheidungen treffen:

```python
# alter_check.py

alter = int(input("Wie alt bist du? "))

if alter < 14:
    print("Du bist noch ein Kind.")
elif alter < 18:
    print("Du bist ein Jugendlicher.")
else:
    print("Du bist erwachsen.")
```

### Vergleichsoperatoren

| Operator | Bedeutung |
|----------|-----------|
| `==` | gleich |
| `!=` | ungleich |
| `<` | kleiner |
| `>` | größer |
| `<=` | kleiner oder gleich |
| `>=` | größer oder gleich |

## Schleifen

### for-Schleife (Wiederholung mit Zähler)

```python
# countdown.py

print("Countdown:")
for i in range(5, 0, -1):
    print(i)
print("Start!")
```

Ausgabe:
```
Countdown:
5
4
3
2
1
Start!
```

### while-Schleife (Wiederholung mit Bedingung)

```python
# raten.py

import random

zahl = random.randint(1, 10)
versuche = 0

while True:
    tipp = int(input("Rate eine Zahl (1-10): "))
    versuche += 1

    if tipp == zahl:
        print(f"Richtig! Du hast {versuche} Versuche gebraucht.")
        break
    elif tipp < zahl:
        print("Zu niedrig!")
    else:
        print("Zu hoch!")
```

## Listen

Listen speichern mehrere Werte:

```python
# listen.py

noten = [2, 1, 3, 2, 1, 2]

print(f"Noten: {noten}")
print(f"Anzahl: {len(noten)}")
print(f"Erste Note: {noten[0]}")
print(f"Letzte Note: {noten[-1]}")
print(f"Durchschnitt: {sum(noten) / len(noten):.2f}")

# Neue Note hinzufügen
noten.append(1)
print(f"Mit neuer Note: {noten}")
```

## Funktionen

Funktionen sind wiederverwendbare Code-Blöcke:

```python
# funktionen.py

def begruesse(name):
    """Diese Funktion begrüßt eine Person."""
    print(f"Hallo, {name}!")

def addiere(a, b):
    """Addiert zwei Zahlen und gibt das Ergebnis zurück."""
    return a + b

# Funktionen aufrufen
begruesse("Max")
begruesse("Anna")

ergebnis = addiere(5, 3)
print(f"5 + 3 = {ergebnis}")
```

## Übung 1: Taschenrechner

Erstelle `rechner.py`:

```python
# Einfacher Taschenrechner

print("=== Taschenrechner ===")

zahl1 = float(input("Erste Zahl: "))
operator = input("Operator (+, -, *, /): ")
zahl2 = float(input("Zweite Zahl: "))

if operator == "+":
    ergebnis = zahl1 + zahl2
elif operator == "-":
    ergebnis = zahl1 - zahl2
elif operator == "*":
    ergebnis = zahl1 * zahl2
elif operator == "/":
    if zahl2 != 0:
        ergebnis = zahl1 / zahl2
    else:
        print("Fehler: Division durch 0!")
        ergebnis = None
else:
    print("Unbekannter Operator!")
    ergebnis = None

if ergebnis is not None:
    print(f"Ergebnis: {zahl1} {operator} {zahl2} = {ergebnis}")
```

## Übung 2: Notenverwaltung

Erstelle `noten.py`:

```python
# Notenverwaltung

noten = []

while True:
    print("\n=== Notenverwaltung ===")
    print("1. Note hinzufügen")
    print("2. Alle Noten anzeigen")
    print("3. Durchschnitt berechnen")
    print("4. Beenden")

    wahl = input("Deine Wahl: ")

    if wahl == "1":
        note = float(input("Note eingeben (1-6): "))
        if 1 <= note <= 6:
            noten.append(note)
            print("Note gespeichert!")
        else:
            print("Ungültige Note!")

    elif wahl == "2":
        if noten:
            print(f"Deine Noten: {noten}")
        else:
            print("Noch keine Noten vorhanden.")

    elif wahl == "3":
        if noten:
            durchschnitt = sum(noten) / len(noten)
            print(f"Durchschnitt: {durchschnitt:.2f}")
        else:
            print("Noch keine Noten vorhanden.")

    elif wahl == "4":
        print("Auf Wiedersehen!")
        break

    else:
        print("Ungültige Eingabe!")
```

## Quiz

1. Wie startest du Python im Terminal?
   - [ ] `python`
   - [x] `python3`
   - [ ] `py`

2. Welcher Datentyp ist `3.14`?
   - [ ] `int`
   - [x] `float`
   - [ ] `str`

3. Was macht `len([1, 2, 3])`?
   - [x] Gibt 3 zurück (Länge der Liste)
   - [ ] Gibt [1, 2, 3] zurück
   - [ ] Löscht die Liste

## Tipps für Anfänger

1. **Einrückung ist wichtig!** Python verwendet Leerzeichen, um Blöcke zu kennzeichnen
2. **Fehler sind normal!** Lies die Fehlermeldungen genau - sie helfen dir
3. **Übung macht den Meister!** Schreibe viele kleine Programme

---

**Vorherige Einheit:** [02 - Terminal-Basics](../02-terminal-basics/README.md)
**Nächste Einheit:** [04 - Webentwicklung](../04-webentwicklung/README.md)
