# Lerneinheit 3: Python-Einführung

## Lernziele

Nach dieser Einheit kannst du:
- Python starten und einfache Befehle ausführen
- Variablen und Datentypen verstehen
- **Dictionaries** verwenden (Schlüssel-Wert-Paare)
- **Dateien lesen und schreiben**
- Fehler mit **try/except** behandeln
- **Module** importieren und nutzen
- Einfache Programme schreiben

---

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

---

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

---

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

---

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

### Variablen-Regeln

```python
# RICHTIG:
name = "Max"
alter_in_jahren = 15
_privat = "geheim"
MAX_WERT = 100    # Konstante (Konvention)

# FALSCH:
2name = "Max"     # Darf nicht mit Zahl beginnen
mein-name = "Max" # Kein Minus erlaubt
class = "10a"     # 'class' ist reserviert
```

---

## Datentypen

### Grundlegende Typen

| Typ | Beschreibung | Beispiel |
|-----|--------------|----------|
| `int` | Ganze Zahl | `42` |
| `float` | Dezimalzahl | `3.14` |
| `str` | Text (String) | `"Hallo"` |
| `bool` | Wahrheitswert | `True`, `False` |

### Container-Typen

| Typ | Beschreibung | Beispiel |
|-----|--------------|----------|
| `list` | Veränderbare Liste | `[1, 2, 3]` |
| `tuple` | Unveränderbare Liste | `(1, 2, 3)` |
| `dict` | Schlüssel-Wert-Paare | `{"name": "Max"}` |
| `set` | Menge (keine Duplikate) | `{1, 2, 3}` |

### Typ prüfen

```python
>>> type(42)
<class 'int'>

>>> type(3.14)
<class 'float'>

>>> type("Hallo")
<class 'str'>

>>> type(True)
<class 'bool'>

>>> type([1, 2, 3])
<class 'list'>

>>> type({"name": "Max"})
<class 'dict'>
```

### Typ umwandeln

```python
>>> int("42")         # String → Integer
42

>>> float("3.14")     # String → Float
3.14

>>> str(42)           # Integer → String
'42'

>>> list("Hallo")     # String → Liste
['H', 'a', 'l', 'l', 'o']

>>> bool(0)           # 0 → False
False

>>> bool(1)           # Alles andere → True
True
```

---

## Strings (Texte)

### String-Erstellung

```python
# Verschiedene Schreibweisen
text1 = "Mit Anführungszeichen"
text2 = 'Mit Apostrophen'
text3 = """Mehrzeiliger
           Text"""

# Escape-Zeichen
text4 = "Zeile 1\nZeile 2"       # \n = Neue Zeile
text5 = "Tab:\tEingerückt"       # \t = Tabulator
text6 = "Ein \"Zitat\""          # \" = Anführungszeichen
```

### String-Methoden

```python
text = "  Hallo Welt!  "

# Leerzeichen entfernen
>>> text.strip()
'Hallo Welt!'

# Groß-/Kleinschreibung
>>> text.strip().upper()
'HALLO WELT!'

>>> text.strip().lower()
'hallo welt!'

>>> text.strip().title()
'Hallo Welt!'

# Ersetzen
>>> "Hallo Welt".replace("Welt", "Python")
'Hallo Python'

# Teilen
>>> "a,b,c".split(",")
['a', 'b', 'c']

# Verbinden
>>> "-".join(['a', 'b', 'c'])
'a-b-c'

# Suchen
>>> "Hallo Welt".find("Welt")
6

>>> "Hallo Welt".startswith("Hallo")
True

>>> "Hallo Welt".endswith("!")
False
```

### String-Formatierung (f-Strings)

```python
name = "Max"
alter = 15
note = 1.7

# f-String (modern, empfohlen)
>>> f"Ich bin {name} und {alter} Jahre alt."
'Ich bin Max und 15 Jahre alt.'

# Formatierung
>>> f"Note: {note:.1f}"          # 1 Dezimalstelle
'Note: 1.7'

>>> f"Nummer: {42:05d}"          # Mit führenden Nullen
'Nummer: 00042'

>>> f"Prozent: {0.75:.0%}"       # Als Prozent
'Prozent: 75%'

>>> f"{'links':<10}|{'rechts':>10}"  # Ausrichtung
'links     |    rechts'
```

---

## Listen

Listen speichern mehrere Werte in einer geordneten Sammlung:

```python
# Liste erstellen
noten = [2, 1, 3, 2, 1, 2]
namen = ["Anna", "Max", "Lisa"]
gemischt = [1, "zwei", 3.0, True]

# Zugriff (Index beginnt bei 0!)
>>> noten[0]          # Erstes Element
2
>>> noten[-1]         # Letztes Element
2
>>> noten[1:4]        # Slice (Index 1 bis 3)
[1, 3, 2]
```

### Listen-Methoden

```python
noten = [2, 3, 1]

# Hinzufügen
noten.append(2)           # Am Ende: [2, 3, 1, 2]
noten.insert(0, 1)        # An Position 0: [1, 2, 3, 1, 2]

# Entfernen
noten.remove(3)           # Ersten Wert 3 entfernen
letzte = noten.pop()      # Letztes Element entfernen und zurückgeben

# Sortieren
noten.sort()              # Aufsteigend sortieren
noten.sort(reverse=True)  # Absteigend sortieren

# Suchen
>>> noten.index(2)        # Position von 2
0
>>> noten.count(2)        # Wie oft kommt 2 vor?
2
>>> 2 in noten            # Ist 2 enthalten?
True
```

### Listen mit Schleifen

```python
namen = ["Anna", "Max", "Lisa"]

# Einfache Iteration
for name in namen:
    print(f"Hallo {name}!")

# Mit Index
for i, name in enumerate(namen):
    print(f"{i+1}. {name}")

# List Comprehension (kompakte Schreibweise)
zahlen = [1, 2, 3, 4, 5]
quadrate = [x**2 for x in zahlen]     # [1, 4, 9, 16, 25]
gerade = [x for x in zahlen if x % 2 == 0]  # [2, 4]
```

---

## Dictionaries (Wörterbücher)

**Dictionaries** speichern Daten als Schlüssel-Wert-Paare:

```python
# Dictionary erstellen
schueler = {
    "name": "Max Mustermann",
    "alter": 15,
    "klasse": "10a",
    "noten": [2, 1, 3]
}
```

### Auf Werte zugreifen

```python
# Mit eckigen Klammern
>>> schueler["name"]
'Max Mustermann'

# Mit get() (sicherer - kein Fehler wenn Key fehlt)
>>> schueler.get("name")
'Max Mustermann'

>>> schueler.get("email", "nicht vorhanden")
'nicht vorhanden'
```

### Werte ändern und hinzufügen

```python
schueler = {"name": "Max", "alter": 15}

# Wert ändern
schueler["alter"] = 16

# Neuen Schlüssel hinzufügen
schueler["email"] = "max@schule.de"

# Schlüssel entfernen
del schueler["email"]
# oder
email = schueler.pop("email", None)

print(schueler)
# {'name': 'Max', 'alter': 16}
```

### Dictionary-Methoden

```python
schueler = {"name": "Max", "alter": 15, "klasse": "10a"}

# Alle Schlüssel
>>> list(schueler.keys())
['name', 'alter', 'klasse']

# Alle Werte
>>> list(schueler.values())
['Max', 15, '10a']

# Alle Paare
>>> list(schueler.items())
[('name', 'Max'), ('alter', 15), ('klasse', '10a')]

# Prüfen ob Schlüssel existiert
>>> "name" in schueler
True

>>> "email" in schueler
False
```

### Durch Dictionaries iterieren

```python
schueler = {"name": "Max", "alter": 15, "klasse": "10a"}

# Nur Schlüssel
for key in schueler:
    print(key)

# Schlüssel und Werte
for key, value in schueler.items():
    print(f"{key}: {value}")
```

### Verschachtelte Dictionaries

```python
klasse = {
    "10a": {
        "klassenlehrer": "Frau Müller",
        "schueler": [
            {"name": "Max", "alter": 15},
            {"name": "Anna", "alter": 16}
        ]
    },
    "10b": {
        "klassenlehrer": "Herr Schmidt",
        "schueler": []
    }
}

# Zugriff auf verschachtelte Daten
>>> klasse["10a"]["klassenlehrer"]
'Frau Müller'

>>> klasse["10a"]["schueler"][0]["name"]
'Max'
```

### Dictionary Comprehension

```python
# Quadratzahlen als Dictionary
>>> {x: x**2 for x in range(1, 6)}
{1: 1, 2: 4, 3: 9, 4: 16, 5: 25}

# Aus Listen erstellen
namen = ["Anna", "Max", "Lisa"]
>>> {name: len(name) for name in namen}
{'Anna': 4, 'Max': 3, 'Lisa': 4}
```

---

## Tuple und Set

### Tuple (unveränderbare Liste)

```python
# Tuple erstellen
koordinaten = (10.5, 20.3)
rgb = (255, 128, 0)

# Zugriff wie bei Listen
>>> koordinaten[0]
10.5

# ABER: Ändern nicht möglich!
koordinaten[0] = 15    # TypeError!

# Tuple Unpacking
x, y = koordinaten
print(f"X: {x}, Y: {y}")

# Mehrere Werte zurückgeben
def min_max(zahlen):
    return min(zahlen), max(zahlen)

minimum, maximum = min_max([3, 1, 4, 1, 5])
```

### Set (Menge ohne Duplikate)

```python
# Set erstellen
farben = {"rot", "grün", "blau"}
zahlen = set([1, 2, 2, 3, 3, 3])  # {1, 2, 3}

# Duplikate entfernen
liste = [1, 2, 2, 3, 3, 3]
>>> list(set(liste))
[1, 2, 3]

# Mengenoperationen
a = {1, 2, 3}
b = {2, 3, 4}

>>> a | b     # Vereinigung
{1, 2, 3, 4}

>>> a & b     # Schnittmenge
{2, 3}

>>> a - b     # Differenz
{1}
```

---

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

### Logische Operatoren

```python
alter = 16
hat_ausweis = True

# and - beide Bedingungen müssen wahr sein
if alter >= 16 and hat_ausweis:
    print("Du darfst Bier kaufen.")

# or - mindestens eine Bedingung muss wahr sein
if alter < 14 or alter > 65:
    print("Ermäßigter Eintritt")

# not - kehrt Wahrheitswert um
if not hat_ausweis:
    print("Bitte Ausweis vorzeigen!")
```

### Ternärer Operator (Kurzform)

```python
alter = 16
status = "erwachsen" if alter >= 18 else "minderjährig"
print(status)  # minderjährig
```

---

## Schleifen

### for-Schleife

```python
# Über Liste iterieren
namen = ["Anna", "Max", "Lisa"]
for name in namen:
    print(f"Hallo {name}!")

# Mit range()
for i in range(5):        # 0, 1, 2, 3, 4
    print(i)

for i in range(2, 6):     # 2, 3, 4, 5
    print(i)

for i in range(10, 0, -2): # 10, 8, 6, 4, 2
    print(i)
```

### while-Schleife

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

### break, continue, else

```python
# break - Schleife sofort beenden
for i in range(10):
    if i == 5:
        break
    print(i)  # 0, 1, 2, 3, 4

# continue - zum nächsten Durchlauf springen
for i in range(5):
    if i == 2:
        continue
    print(i)  # 0, 1, 3, 4

# else - wird ausgeführt wenn Schleife ohne break endet
for i in range(3):
    print(i)
else:
    print("Fertig!")  # Wird ausgeführt
```

---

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

### Parameter und Argumente

```python
# Standardwerte
def begruesse(name, gruss="Hallo"):
    print(f"{gruss}, {name}!")

begruesse("Max")              # Hallo, Max!
begruesse("Max", "Hi")        # Hi, Max!

# Keyword-Argumente
begruesse(gruss="Servus", name="Max")  # Servus, Max!

# Beliebig viele Argumente
def summe(*zahlen):
    return sum(zahlen)

>>> summe(1, 2, 3, 4, 5)
15

# Beliebig viele Keyword-Argumente
def info(**daten):
    for key, value in daten.items():
        print(f"{key}: {value}")

info(name="Max", alter=15, klasse="10a")
```

### Lambda-Funktionen (Kurzform)

```python
# Normale Funktion
def verdoppeln(x):
    return x * 2

# Lambda-Funktion (einzeilig)
verdoppeln = lambda x: x * 2

# Nützlich für sort() und filter()
namen = ["Max", "Anna", "Lisa"]
namen.sort(key=lambda x: len(x))  # Nach Länge sortieren
```

---

## Datei-Ein-/Ausgabe

### Textdateien lesen

```python
# Datei lesen (komplett)
with open("datei.txt", "r", encoding="utf-8") as f:
    inhalt = f.read()
    print(inhalt)

# Zeilenweise lesen
with open("datei.txt", "r", encoding="utf-8") as f:
    for zeile in f:
        print(zeile.strip())

# Alle Zeilen als Liste
with open("datei.txt", "r", encoding="utf-8") as f:
    zeilen = f.readlines()
```

### Textdateien schreiben

```python
# Neue Datei schreiben (überschreibt existierende!)
with open("ausgabe.txt", "w", encoding="utf-8") as f:
    f.write("Zeile 1\n")
    f.write("Zeile 2\n")

# An Datei anhängen
with open("log.txt", "a", encoding="utf-8") as f:
    f.write("Neue Zeile\n")

# Mehrere Zeilen schreiben
zeilen = ["Zeile 1", "Zeile 2", "Zeile 3"]
with open("ausgabe.txt", "w", encoding="utf-8") as f:
    f.writelines(line + "\n" for line in zeilen)
```

### Das `with`-Statement

```python
# with schließt die Datei automatisch!
with open("datei.txt", "r") as f:
    inhalt = f.read()
# Datei ist hier automatisch geschlossen

# Ohne with (nicht empfohlen):
f = open("datei.txt", "r")
inhalt = f.read()
f.close()  # Muss manuell geschlossen werden!
```

### Dateimodi

| Modus | Beschreibung |
|-------|--------------|
| `"r"` | Lesen (Read) - Datei muss existieren |
| `"w"` | Schreiben (Write) - überschreibt Datei |
| `"a"` | Anhängen (Append) - fügt am Ende hinzu |
| `"x"` | Erstellen - Fehler wenn Datei existiert |
| `"rb"` | Binär lesen (für Bilder, etc.) |
| `"wb"` | Binär schreiben |

### CSV-Dateien

```python
import csv

# CSV lesen
with open("daten.csv", "r", encoding="utf-8") as f:
    reader = csv.reader(f)
    for row in reader:
        print(row)  # row ist eine Liste

# CSV mit Kopfzeile lesen
with open("daten.csv", "r", encoding="utf-8") as f:
    reader = csv.DictReader(f)
    for row in reader:
        print(row)  # row ist ein Dictionary

# CSV schreiben
with open("ausgabe.csv", "w", encoding="utf-8", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["Name", "Alter", "Note"])
    writer.writerow(["Max", 15, 2])
    writer.writerow(["Anna", 16, 1])
```

### JSON-Dateien

```python
import json

# JSON lesen
with open("daten.json", "r", encoding="utf-8") as f:
    daten = json.load(f)

# JSON schreiben
daten = {"name": "Max", "alter": 15, "noten": [2, 1, 3]}
with open("ausgabe.json", "w", encoding="utf-8") as f:
    json.dump(daten, f, indent=2, ensure_ascii=False)

# String zu Dictionary
json_string = '{"name": "Max", "alter": 15}'
>>> json.loads(json_string)
{'name': 'Max', 'alter': 15}

# Dictionary zu String
>>> json.dumps({"name": "Max"}, indent=2)
'{\n  "name": "Max"\n}'
```

---

## Fehlerbehandlung (try/except)

### Grundlagen

```python
try:
    zahl = int(input("Gib eine Zahl ein: "))
    ergebnis = 10 / zahl
    print(f"10 / {zahl} = {ergebnis}")
except ValueError:
    print("Das war keine gültige Zahl!")
except ZeroDivisionError:
    print("Division durch Null ist nicht erlaubt!")
except Exception as e:
    print(f"Unbekannter Fehler: {e}")
```

### try/except/else/finally

```python
try:
    datei = open("daten.txt", "r")
    inhalt = datei.read()
except FileNotFoundError:
    print("Datei nicht gefunden!")
else:
    # Wird nur ausgeführt wenn kein Fehler
    print(f"Datei gelesen: {len(inhalt)} Zeichen")
finally:
    # Wird IMMER ausgeführt
    if 'datei' in locals():
        datei.close()
```

### Häufige Fehlertypen

| Fehler | Bedeutung | Beispiel |
|--------|-----------|----------|
| `ValueError` | Falscher Wert | `int("abc")` |
| `TypeError` | Falscher Typ | `"text" + 5` |
| `IndexError` | Index außerhalb | `liste[100]` |
| `KeyError` | Key nicht gefunden | `dict["xyz"]` |
| `FileNotFoundError` | Datei fehlt | `open("xyz.txt")` |
| `ZeroDivisionError` | Division durch 0 | `10 / 0` |
| `AttributeError` | Attribut fehlt | `"text".xyz()` |

### Eigene Fehler werfen

```python
def teile(a, b):
    if b == 0:
        raise ValueError("Division durch Null nicht erlaubt!")
    return a / b

try:
    ergebnis = teile(10, 0)
except ValueError as e:
    print(f"Fehler: {e}")
```

---

## Module importieren

### Standard-Module

```python
# Modul komplett importieren
import math
>>> math.sqrt(16)
4.0

# Nur bestimmte Funktionen
from random import randint, choice
>>> randint(1, 10)
7

# Mit Alias
import datetime as dt
>>> dt.datetime.now()
datetime.datetime(2026, 1, 24, ...)

# Alles importieren (nicht empfohlen!)
from os import *
```

### Nützliche Standard-Module

```python
# Mathematik
import math
>>> math.pi             # 3.141592...
>>> math.sqrt(16)       # 4.0
>>> math.ceil(3.2)      # 4
>>> math.floor(3.8)     # 3

# Zufallszahlen
import random
>>> random.randint(1, 10)
>>> random.choice(["a", "b", "c"])
>>> random.shuffle(liste)

# Datum und Zeit
from datetime import datetime, timedelta
>>> datetime.now()
>>> datetime.now().strftime("%d.%m.%Y %H:%M")

# Betriebssystem
import os
>>> os.getcwd()          # Aktueller Ordner
>>> os.listdir(".")      # Dateien auflisten
>>> os.path.exists("datei.txt")

# System und Argumente
import sys
>>> sys.argv             # Kommandozeilenargumente
>>> sys.exit(0)          # Programm beenden
```

---

## Übung 1: Taschenrechner

Erstelle `rechner.py`:

```python
# Einfacher Taschenrechner

def rechne(a, operator, b):
    """Führt eine Rechenoperation durch."""
    if operator == "+":
        return a + b
    elif operator == "-":
        return a - b
    elif operator == "*":
        return a * b
    elif operator == "/":
        if b != 0:
            return a / b
        else:
            raise ValueError("Division durch 0!")
    else:
        raise ValueError(f"Unbekannter Operator: {operator}")

print("=== Taschenrechner ===")

try:
    zahl1 = float(input("Erste Zahl: "))
    operator = input("Operator (+, -, *, /): ")
    zahl2 = float(input("Zweite Zahl: "))

    ergebnis = rechne(zahl1, operator, zahl2)
    print(f"Ergebnis: {zahl1} {operator} {zahl2} = {ergebnis}")

except ValueError as e:
    print(f"Fehler: {e}")
```

## Übung 2: Adressbuch mit Datei

Erstelle `adressbuch.py`:

```python
#!/usr/bin/env python3
"""
Einfaches Adressbuch mit Datei-Speicherung.
Demonstriert Dictionaries und Datei-I/O.
"""

import json
import os

DATEI = "kontakte.json"

def lade_kontakte():
    """Lädt Kontakte aus JSON-Datei."""
    if os.path.exists(DATEI):
        with open(DATEI, "r", encoding="utf-8") as f:
            return json.load(f)
    return {}

def speichere_kontakte(kontakte):
    """Speichert Kontakte in JSON-Datei."""
    with open(DATEI, "w", encoding="utf-8") as f:
        json.dump(kontakte, f, indent=2, ensure_ascii=False)

def zeige_menue():
    """Zeigt das Hauptmenü."""
    print("\n=== Adressbuch ===")
    print("1. Kontakt hinzufügen")
    print("2. Kontakt suchen")
    print("3. Alle Kontakte anzeigen")
    print("4. Kontakt löschen")
    print("5. Beenden")
    return input("Deine Wahl: ")

def kontakt_hinzufuegen(kontakte):
    """Fügt einen neuen Kontakt hinzu."""
    name = input("Name: ").strip()
    if not name:
        print("Name darf nicht leer sein!")
        return

    kontakte[name] = {
        "telefon": input("Telefon: ").strip(),
        "email": input("E-Mail: ").strip(),
        "notiz": input("Notiz (optional): ").strip()
    }
    speichere_kontakte(kontakte)
    print(f"Kontakt '{name}' gespeichert!")

def kontakt_suchen(kontakte):
    """Sucht einen Kontakt."""
    suche = input("Name suchen: ").strip().lower()
    gefunden = False

    for name, daten in kontakte.items():
        if suche in name.lower():
            print(f"\n{name}:")
            print(f"  Telefon: {daten.get('telefon', '-')}")
            print(f"  E-Mail: {daten.get('email', '-')}")
            if daten.get('notiz'):
                print(f"  Notiz: {daten['notiz']}")
            gefunden = True

    if not gefunden:
        print("Kein Kontakt gefunden.")

def alle_anzeigen(kontakte):
    """Zeigt alle Kontakte."""
    if not kontakte:
        print("Keine Kontakte vorhanden.")
        return

    print(f"\n{len(kontakte)} Kontakt(e):")
    for name in sorted(kontakte.keys()):
        print(f"  - {name}")

def kontakt_loeschen(kontakte):
    """Löscht einen Kontakt."""
    name = input("Name zum Löschen: ").strip()
    if name in kontakte:
        del kontakte[name]
        speichere_kontakte(kontakte)
        print(f"Kontakt '{name}' gelöscht!")
    else:
        print("Kontakt nicht gefunden.")

def main():
    """Hauptprogramm."""
    kontakte = lade_kontakte()

    while True:
        wahl = zeige_menue()

        if wahl == "1":
            kontakt_hinzufuegen(kontakte)
        elif wahl == "2":
            kontakt_suchen(kontakte)
        elif wahl == "3":
            alle_anzeigen(kontakte)
        elif wahl == "4":
            kontakt_loeschen(kontakte)
        elif wahl == "5":
            print("Auf Wiedersehen!")
            break
        else:
            print("Ungültige Eingabe!")

if __name__ == "__main__":
    main()
```

## Übung 3: Notenverwaltung mit Dictionary

Erstelle `noten_dict.py`:

```python
#!/usr/bin/env python3
"""
Erweiterte Notenverwaltung mit Dictionaries.
"""

import json
from datetime import datetime

def main():
    # Dictionary: Fach → Liste von Noten
    faecher = {}

    while True:
        print("\n=== Notenverwaltung ===")
        print("1. Note hinzufügen")
        print("2. Fach anzeigen")
        print("3. Übersicht aller Fächer")
        print("4. Als JSON speichern")
        print("5. Beenden")

        wahl = input("Deine Wahl: ")

        if wahl == "1":
            fach = input("Fach: ").strip().title()
            try:
                note = float(input("Note (1-6): "))
                if not 1 <= note <= 6:
                    print("Note muss zwischen 1 und 6 sein!")
                    continue

                if fach not in faecher:
                    faecher[fach] = []

                faecher[fach].append({
                    "note": note,
                    "datum": datetime.now().strftime("%d.%m.%Y")
                })
                print(f"Note {note} in {fach} gespeichert!")

            except ValueError:
                print("Ungültige Eingabe!")

        elif wahl == "2":
            fach = input("Welches Fach? ").strip().title()
            if fach in faecher and faecher[fach]:
                print(f"\n{fach}:")
                noten = [n["note"] for n in faecher[fach]]
                for eintrag in faecher[fach]:
                    print(f"  {eintrag['datum']}: {eintrag['note']}")
                print(f"  Durchschnitt: {sum(noten)/len(noten):.2f}")
            else:
                print("Keine Noten in diesem Fach.")

        elif wahl == "3":
            if not faecher:
                print("Noch keine Fächer vorhanden.")
            else:
                print("\nÜbersicht:")
                for fach, noten_liste in sorted(faecher.items()):
                    noten = [n["note"] for n in noten_liste]
                    schnitt = sum(noten) / len(noten)
                    print(f"  {fach}: {len(noten)} Noten, Ø {schnitt:.2f}")

        elif wahl == "4":
            with open("noten.json", "w", encoding="utf-8") as f:
                json.dump(faecher, f, indent=2, ensure_ascii=False)
            print("Gespeichert als noten.json")

        elif wahl == "5":
            print("Auf Wiedersehen!")
            break

if __name__ == "__main__":
    main()
```

---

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

4. Wie greift man auf den Wert "Max" in `d = {"name": "Max"}` zu?
   - [x] `d["name"]`
   - [ ] `d.name`
   - [ ] `d(name)`

5. Was macht `with open("datei.txt", "w") as f:`?
   - [ ] Liest eine Datei
   - [x] Öffnet eine Datei zum Schreiben
   - [ ] Löscht eine Datei

6. Welcher Block wird bei einem Fehler ausgeführt?
   - [ ] `try`
   - [x] `except`
   - [ ] `finally`

7. Was gibt `[x**2 for x in range(3)]` zurück?
   - [x] `[0, 1, 4]`
   - [ ] `[1, 4, 9]`
   - [ ] `[0, 2, 4]`

8. Wie importiert man nur `randint` aus dem `random`-Modul?
   - [ ] `import randint from random`
   - [x] `from random import randint`
   - [ ] `import random.randint`

---

## Tipps für Anfänger

1. **Einrückung ist wichtig!** Python verwendet Leerzeichen, um Blöcke zu kennzeichnen
2. **Fehler sind normal!** Lies die Fehlermeldungen genau - sie helfen dir
3. **Übung macht den Meister!** Schreibe viele kleine Programme
4. **Nutze f-Strings!** `f"Hallo {name}"` ist lesbarer als `"Hallo " + name`
5. **Dictionaries sind mächtig!** Nutze sie statt vieler einzelner Variablen
6. **`with` für Dateien!** Garantiert, dass Dateien geschlossen werden

---

**Vorherige Einheit:** [02 - Terminal-Basics](../02-terminal-basics/README.md)
**Nächste Einheit:** [04 - Webentwicklung](../04-webentwicklung/README.md)
