# Lerneinheit 5: Datenbanken

## Lernziele

Nach dieser Einheit kannst du:
- Erklären, was eine Datenbank ist und warum wir sie brauchen
- Die wichtigsten SQL-Datentypen unterscheiden
- Tabellen mit Primär- und Fremdschlüsseln erstellen
- Datenbank-Normalisierung verstehen (1NF, 2NF, 3NF)
- Komplexe SQL-Abfragen mit JOINs schreiben
- NULL-Werte richtig behandeln

---

## Was ist eine Datenbank?

Eine **Datenbank** ist ein organisiertes System zur Speicherung von Daten.
Stell dir eine riesige Excel-Tabelle vor, nur viel mächtiger!

### Warum Datenbanken?

| Problem ohne DB | Lösung mit DB |
|-----------------|---------------|
| Daten in vielen Dateien verstreut | Alles an einem Ort |
| Schwer zu durchsuchen | Schnelle Abfragen mit SQL |
| Inkonsistente Daten | Regeln für Datenintegrität |
| Keine gleichzeitige Nutzung | Mehrere Nutzer gleichzeitig |

### Arten von Datenbanken

```
┌─────────────────────────────────────────────────────────────────┐
│                     DATENBANK-TYPEN                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  Relationale DB          │  Dokumenten-DB    │  Key-Value      │
│  (SQL)                   │  (NoSQL)          │  (Cache)        │
│  ─────────────────       │  ─────────────    │  ────────────   │
│  • SQLite                │  • MongoDB        │  • Redis        │
│  • PostgreSQL            │  • CouchDB        │  • Memcached    │
│  • MySQL                 │  • Firebase       │                 │
│  • MariaDB               │                   │                 │
│                                                                 │
│  Wir lernen: SQLite (einfachste relationale Datenbank)         │
└─────────────────────────────────────────────────────────────────┘
```

---

## SQLite: Einfache Dateibasierte Datenbank

**SQLite** ist perfekt zum Lernen:
- Keine Server-Installation nötig
- Eine Datenbank = Eine Datei (z.B. `schule.db`)
- Wird überall verwendet (Firefox, Android, iOS, Chrome, ...)

### SQLite starten

```bash
# Terminal öffnen und neue Datenbank erstellen
sqlite3 ~/uebungen/schule.db

# Du siehst:
# SQLite version 3.x.x
# sqlite>

# Beenden: .quit oder Ctrl+D
```

### Wichtige SQLite-Befehle

| Befehl | Funktion |
|--------|----------|
| `.tables` | Alle Tabellen anzeigen |
| `.schema tabelle` | Struktur einer Tabelle |
| `.mode column` | Schönere Ausgabe |
| `.headers on` | Spaltenüberschriften |
| `.quit` | Beenden |
| `.help` | Hilfe |

---

## Datentypen in SQLite

**Wichtig:** SQLite verwendet ein einfaches Typsystem. Andere Datenbanken haben mehr Typen.

### Die 5 SQLite-Speicherklassen

| Typ | Beschreibung | Beispiele |
|-----|--------------|-----------|
| `NULL` | Kein Wert / Unbekannt | `NULL` |
| `INTEGER` | Ganze Zahlen | `42`, `-17`, `0` |
| `REAL` | Dezimalzahlen | `3.14`, `-0.5`, `2.0` |
| `TEXT` | Text/Zeichenketten | `'Hallo'`, `'Max Mustermann'` |
| `BLOB` | Binärdaten (Bilder, Dateien) | Rohe Bytes |

### Wann welchen Typ verwenden?

```
┌─────────────────────────────────────────────────────────────────┐
│                     DATENTYP-AUSWAHL                            │
├─────────────────────────────────────────────────────────────────┤
│  Daten                    │  Typ           │  Beispiel         │
│  ────────────────────────────────────────────────────────────   │
│  ID, Anzahl, Alter        │  INTEGER       │  id INTEGER       │
│  Preis, Note, Gewicht     │  REAL          │  preis REAL       │
│  Name, Beschreibung       │  TEXT          │  name TEXT        │
│  Datum, Zeitstempel       │  TEXT          │  datum TEXT       │
│  Ja/Nein (Boolean)        │  INTEGER       │  aktiv INTEGER    │
│  Bild, Datei              │  BLOB          │  foto BLOB        │
└─────────────────────────────────────────────────────────────────┘
```

### Beispiel: Verschiedene Datentypen

```sql
CREATE TABLE produkte (
    id INTEGER PRIMARY KEY,           -- Ganze Zahl, automatisch
    name TEXT NOT NULL,               -- Text, muss vorhanden sein
    preis REAL NOT NULL,              -- Dezimalzahl
    lagerbestand INTEGER DEFAULT 0,   -- Ganze Zahl, Standard: 0
    beschreibung TEXT,                -- Text, kann leer sein
    erstellt TEXT DEFAULT CURRENT_TIMESTAMP  -- Datum als Text
);

-- Daten einfügen
INSERT INTO produkte (name, preis, lagerbestand)
VALUES ('Stift', 1.50, 100);

INSERT INTO produkte (name, preis, lagerbestand, beschreibung)
VALUES ('Heft', 2.99, 50, 'Kariert, DIN A4');
```

---

## Schlüssel und Beziehungen

### Primärschlüssel (PRIMARY KEY)

Der **Primärschlüssel** identifiziert jede Zeile eindeutig.

```sql
-- id ist der Primärschlüssel
CREATE TABLE schueler (
    id INTEGER PRIMARY KEY AUTOINCREMENT,  -- Wird automatisch hochgezählt
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL
);
```

**Wichtig:**
- Jede Tabelle sollte einen Primärschlüssel haben
- Der Wert muss eindeutig sein (keine Duplikate)
- Der Wert darf nicht NULL sein
- `AUTOINCREMENT` zählt automatisch: 1, 2, 3, ...

### Fremdschlüssel (FOREIGN KEY)

Ein **Fremdschlüssel** verweist auf einen Primärschlüssel in einer anderen Tabelle.

```sql
CREATE TABLE klassen (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,          -- z.B. "9a", "10b"
    klassenlehrer TEXT
);

CREATE TABLE schueler (
    id INTEGER PRIMARY KEY,
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL,
    klassen_id INTEGER,          -- Fremdschlüssel!
    FOREIGN KEY (klassen_id) REFERENCES klassen(id)
);
```

```
┌─────────────────┐         ┌─────────────────┐
│     klassen     │         │    schueler     │
├─────────────────┤         ├─────────────────┤
│ id (PK)         │◄────────│ klassen_id (FK) │
│ name            │         │ id (PK)         │
│ klassenlehrer   │         │ vorname         │
└─────────────────┘         │ nachname        │
                            └─────────────────┘
     (1)                         (N)
     Eine Klasse        hat      Viele Schüler
```

---

## Datenbank-Normalisierung

**Normalisierung** bedeutet, Daten so zu organisieren, dass:
- Keine Daten doppelt gespeichert werden (Redundanz vermeiden)
- Änderungen einfach sind
- Die Datenbank konsistent bleibt

### Schlechtes Beispiel (nicht normalisiert)

```sql
-- SCHLECHT: Daten werden wiederholt!
CREATE TABLE schueler_schlecht (
    id INTEGER,
    vorname TEXT,
    nachname TEXT,
    klassenname TEXT,        -- "9a" wird 30x gespeichert!
    klassenlehrer TEXT,      -- "Frau Müller" wird 30x gespeichert!
    klassenraum TEXT         -- "R204" wird 30x gespeichert!
);
```

**Probleme:**
- Wenn der Klassenlehrer wechselt → 30 Zeilen ändern
- Viel Speicherplatz verschwendet
- Tippfehler möglich ("9a" vs "9A")

### Erste Normalform (1NF)

**Regel:** Jede Zelle enthält nur einen Wert (keine Listen).

```sql
-- SCHLECHT: Liste in einer Zelle
CREATE TABLE schueler_schlecht (
    name TEXT,
    hobbys TEXT    -- "Fußball, Schwimmen, Lesen" ← FALSCH!
);

-- GUT: Separate Tabelle für Hobbys (1NF)
CREATE TABLE schueler (
    id INTEGER PRIMARY KEY,
    name TEXT
);

CREATE TABLE hobbys (
    id INTEGER PRIMARY KEY,
    schueler_id INTEGER,
    hobby TEXT,
    FOREIGN KEY (schueler_id) REFERENCES schueler(id)
);
```

### Zweite Normalform (2NF)

**Regel:** Alle Nicht-Schlüssel-Spalten hängen vom gesamten Primärschlüssel ab.

```sql
-- SCHLECHT: lehrer_name hängt nur von fach_id ab
CREATE TABLE noten_schlecht (
    schueler_id INTEGER,
    fach_id INTEGER,
    note REAL,
    lehrer_name TEXT,    -- Gehört zum Fach, nicht zur Note!
    PRIMARY KEY (schueler_id, fach_id)
);

-- GUT: Lehrer in separate Tabelle (2NF)
CREATE TABLE faecher (
    id INTEGER PRIMARY KEY,
    name TEXT,
    lehrer_name TEXT
);

CREATE TABLE noten (
    schueler_id INTEGER,
    fach_id INTEGER,
    note REAL,
    PRIMARY KEY (schueler_id, fach_id),
    FOREIGN KEY (fach_id) REFERENCES faecher(id)
);
```

### Dritte Normalform (3NF)

**Regel:** Keine transitiven Abhängigkeiten (A → B → C).

```sql
-- SCHLECHT: stadt → plz ist transitiv
CREATE TABLE schueler_schlecht (
    id INTEGER PRIMARY KEY,
    name TEXT,
    stadt TEXT,
    plz TEXT    -- PLZ hängt von Stadt ab, nicht vom Schüler!
);

-- GUT: Orte in separate Tabelle (3NF)
CREATE TABLE orte (
    plz TEXT PRIMARY KEY,
    stadt TEXT
);

CREATE TABLE schueler (
    id INTEGER PRIMARY KEY,
    name TEXT,
    plz TEXT,
    FOREIGN KEY (plz) REFERENCES orte(plz)
);
```

### Zusammenfassung Normalisierung

```
┌─────────────────────────────────────────────────────────────────┐
│                   NORMALFORMEN                                  │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  1NF: Keine Listen in Zellen                                   │
│       ✗ hobbys = "Lesen, Sport"                                │
│       ✓ hobby = "Lesen" (neue Zeile für jedes Hobby)           │
│                                                                 │
│  2NF: Alles hängt vom ganzen Schlüssel ab                      │
│       (Bei zusammengesetzten Schlüsseln wichtig)               │
│                                                                 │
│  3NF: Keine Abhängigkeiten zwischen Nicht-Schlüsseln           │
│       ✗ stadt → plz (plz hängt von stadt ab)                   │
│       ✓ Separate Orte-Tabelle                                  │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## NULL-Werte verstehen

`NULL` bedeutet "kein Wert" oder "unbekannt" - **nicht** 0 oder "".

### NULL vs. Leerer String vs. 0

```sql
CREATE TABLE test (
    id INTEGER PRIMARY KEY,
    wert_null INTEGER,      -- Kann NULL sein
    wert_leer TEXT,
    wert_null_nicht INTEGER NOT NULL  -- Darf NICHT NULL sein
);

-- Verschiedene Werte einfügen
INSERT INTO test (wert_null, wert_leer) VALUES (NULL, '');      -- NULL und leerer String
INSERT INTO test (wert_null, wert_leer) VALUES (0, 'Text');     -- 0 und Text
INSERT INTO test (wert_null, wert_leer) VALUES (42, NULL);      -- Zahl und NULL
```

### NULL in Abfragen

```sql
-- ACHTUNG: NULL verhält sich besonders!

-- FALSCH: Das funktioniert NICHT!
SELECT * FROM test WHERE wert_null = NULL;    -- Findet NICHTS!

-- RICHTIG: IS NULL verwenden
SELECT * FROM test WHERE wert_null IS NULL;
SELECT * FROM test WHERE wert_null IS NOT NULL;

-- COALESCE: Ersatzwert für NULL
SELECT COALESCE(wert_null, 0) FROM test;  -- NULL wird zu 0
```

---

## Constraints (Einschränkungen)

Constraints sind Regeln, die die Datenbank automatisch durchsetzt.

### Übersicht der wichtigsten Constraints

| Constraint | Bedeutung | Beispiel |
|------------|-----------|----------|
| `PRIMARY KEY` | Eindeutige ID | `id INTEGER PRIMARY KEY` |
| `NOT NULL` | Wert muss vorhanden sein | `name TEXT NOT NULL` |
| `UNIQUE` | Wert muss einzigartig sein | `email TEXT UNIQUE` |
| `DEFAULT` | Standardwert | `aktiv INTEGER DEFAULT 1` |
| `CHECK` | Eigene Bedingung | `note REAL CHECK(note >= 1 AND note <= 6)` |
| `FOREIGN KEY` | Verweis auf andere Tabelle | `FOREIGN KEY (x) REFERENCES y(z)` |

### Beispiel mit allen Constraints

```sql
CREATE TABLE schueler (
    -- PRIMARY KEY: Eindeutig, automatisch nummeriert
    id INTEGER PRIMARY KEY AUTOINCREMENT,

    -- NOT NULL: Muss ausgefüllt werden
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL,

    -- UNIQUE: Keine doppelten Emails
    email TEXT UNIQUE,

    -- DEFAULT: Standardwert wenn nicht angegeben
    aktiv INTEGER DEFAULT 1,

    -- CHECK: Note muss zwischen 1 und 6 liegen
    letzte_note REAL CHECK(letzte_note >= 1.0 AND letzte_note <= 6.0),

    -- FOREIGN KEY: Verweis auf Klassen-Tabelle
    klassen_id INTEGER,
    FOREIGN KEY (klassen_id) REFERENCES klassen(id)
);
```

---

## SQL-Grundbefehle

### Daten einfügen (INSERT)

```sql
-- Einzelne Zeile
INSERT INTO schueler (vorname, nachname, klasse)
VALUES ('Max', 'Mustermann', '9a');

-- Mehrere Zeilen auf einmal
INSERT INTO schueler (vorname, nachname, klasse)
VALUES
    ('Anna', 'Schmidt', '9a'),
    ('Tim', 'Weber', '9b'),
    ('Lisa', 'Meyer', '9a');
```

### Daten abfragen (SELECT)

```sql
-- Alle Spalten und Zeilen
SELECT * FROM schueler;

-- Nur bestimmte Spalten
SELECT vorname, nachname FROM schueler;

-- Mit Bedingung (WHERE)
SELECT * FROM schueler WHERE klasse = '9a';

-- Sortiert (ORDER BY)
SELECT * FROM schueler ORDER BY nachname ASC;  -- A-Z
SELECT * FROM schueler ORDER BY nachname DESC; -- Z-A

-- Begrenzt (LIMIT)
SELECT * FROM schueler LIMIT 10;

-- Kombiniert
SELECT vorname, nachname
FROM schueler
WHERE klasse = '9a'
ORDER BY nachname
LIMIT 5;
```

### Daten aktualisieren (UPDATE)

```sql
-- Eine Zeile ändern
UPDATE schueler SET klasse = '10a' WHERE id = 1;

-- Mehrere Spalten ändern
UPDATE schueler
SET klasse = '10a', email = 'max@schule.de'
WHERE id = 1;

-- VORSICHT: Ohne WHERE werden ALLE Zeilen geändert!
```

### Daten löschen (DELETE)

```sql
-- Eine Zeile löschen
DELETE FROM schueler WHERE id = 3;

-- Mehrere Zeilen löschen
DELETE FROM schueler WHERE klasse = '9b';

-- VORSICHT: Ohne WHERE werden ALLE Zeilen gelöscht!
DELETE FROM schueler;  -- Löscht ALLES!
```

---

## JOIN: Tabellen verbinden

```sql
-- Beispiel-Tabellen
CREATE TABLE klassen (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TABLE schueler (
    id INTEGER PRIMARY KEY,
    vorname TEXT,
    nachname TEXT,
    klassen_id INTEGER,
    FOREIGN KEY (klassen_id) REFERENCES klassen(id)
);

-- Daten
INSERT INTO klassen VALUES (1, '9a'), (2, '9b'), (3, '10a');
INSERT INTO schueler VALUES (1, 'Max', 'Mustermann', 1);
INSERT INTO schueler VALUES (2, 'Anna', 'Schmidt', 1);
INSERT INTO schueler VALUES (3, 'Tim', 'Weber', 2);
```

### INNER JOIN (nur übereinstimmende)

```sql
SELECT s.vorname, s.nachname, k.name as klasse
FROM schueler s
INNER JOIN klassen k ON s.klassen_id = k.id;

-- Ergebnis:
-- Max    Mustermann  9a
-- Anna   Schmidt     9a
-- Tim    Weber       9b
```

### LEFT JOIN (alle aus linker Tabelle)

```sql
-- Zeigt auch Schüler ohne Klasse
SELECT s.vorname, k.name as klasse
FROM schueler s
LEFT JOIN klassen k ON s.klassen_id = k.id;
```

---

## Aggregatfunktionen

| Funktion | Beschreibung | Beispiel |
|----------|--------------|----------|
| `COUNT(*)` | Anzahl Zeilen | `SELECT COUNT(*) FROM schueler;` |
| `SUM(x)` | Summe | `SELECT SUM(punkte) FROM ergebnisse;` |
| `AVG(x)` | Durchschnitt | `SELECT AVG(note) FROM noten;` |
| `MIN(x)` | Kleinster Wert | `SELECT MIN(note) FROM noten;` |
| `MAX(x)` | Größter Wert | `SELECT MAX(note) FROM noten;` |

### GROUP BY: Gruppieren

```sql
-- Durchschnittsnote pro Fach
SELECT fach, AVG(note) as durchschnitt
FROM noten
GROUP BY fach;

-- Anzahl Schüler pro Klasse
SELECT klasse, COUNT(*) as anzahl
FROM schueler
GROUP BY klasse;

-- Mit HAVING: Nur Gruppen mit Bedingung
SELECT fach, AVG(note) as durchschnitt
FROM noten
GROUP BY fach
HAVING AVG(note) < 3.0;  -- Nur Fächer mit Schnitt besser als 3.0
```

---

## Praktisches Projekt: Schulbibliothek

Eine vollständig normalisierte Bibliotheks-Datenbank:

```sql
-- 1. Datenbank erstellen
-- sqlite3 ~/uebungen/bibliothek.db

-- 2. Tabellen erstellen (3NF)
CREATE TABLE autoren (
    id INTEGER PRIMARY KEY,
    vorname TEXT,
    nachname TEXT NOT NULL,
    geburtsjahr INTEGER
);

CREATE TABLE verlage (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    ort TEXT
);

CREATE TABLE buecher (
    id INTEGER PRIMARY KEY,
    titel TEXT NOT NULL,
    autor_id INTEGER,
    verlag_id INTEGER,
    isbn TEXT UNIQUE,
    erscheinungsjahr INTEGER,
    exemplare INTEGER DEFAULT 1,
    FOREIGN KEY (autor_id) REFERENCES autoren(id),
    FOREIGN KEY (verlag_id) REFERENCES verlage(id)
);

CREATE TABLE schueler (
    id INTEGER PRIMARY KEY,
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL,
    klasse TEXT
);

CREATE TABLE ausleihen (
    id INTEGER PRIMARY KEY,
    buch_id INTEGER NOT NULL,
    schueler_id INTEGER NOT NULL,
    ausgeliehen DATE NOT NULL DEFAULT CURRENT_DATE,
    rueckgabe DATE,
    FOREIGN KEY (buch_id) REFERENCES buecher(id),
    FOREIGN KEY (schueler_id) REFERENCES schueler(id)
);

-- 3. Testdaten einfügen
INSERT INTO autoren (vorname, nachname, geburtsjahr) VALUES
    ('Antoine', 'de Saint-Exupéry', 1900),
    ('J.K.', 'Rowling', 1965),
    ('Wolfgang', 'Herrndorf', 1965);

INSERT INTO verlage (name, ort) VALUES
    ('Carlsen', 'Hamburg'),
    ('Rowohlt', 'Reinbek');

INSERT INTO buecher (titel, autor_id, verlag_id, isbn, erscheinungsjahr, exemplare) VALUES
    ('Der kleine Prinz', 1, 2, '978-3-499-10733-6', 1943, 3),
    ('Harry Potter und der Stein der Weisen', 2, 1, '978-3-551-35401-3', 1997, 5),
    ('Tschick', 3, 2, '978-3-499-25635-6', 2010, 2);

INSERT INTO schueler (vorname, nachname, klasse) VALUES
    ('Max', 'Mustermann', '9a'),
    ('Anna', 'Schmidt', '9b'),
    ('Tim', 'Weber', '10a');

-- 4. Nützliche Abfragen

-- Alle Bücher mit Autor und Verlag
SELECT
    b.titel,
    a.vorname || ' ' || a.nachname AS autor,
    v.name AS verlag,
    b.erscheinungsjahr
FROM buecher b
LEFT JOIN autoren a ON b.autor_id = a.id
LEFT JOIN verlage v ON b.verlag_id = v.id;

-- Aktuell ausgeliehene Bücher
SELECT
    b.titel,
    s.vorname || ' ' || s.nachname AS ausgeliehen_von,
    au.ausgeliehen
FROM ausleihen au
JOIN buecher b ON au.buch_id = b.id
JOIN schueler s ON au.schueler_id = s.id
WHERE au.rueckgabe IS NULL;

-- Beliebteste Bücher (wie oft ausgeliehen)
SELECT
    b.titel,
    COUNT(au.id) AS ausleihungen
FROM buecher b
LEFT JOIN ausleihen au ON b.id = au.buch_id
GROUP BY b.id
ORDER BY ausleihungen DESC;
```

---

## Übungen

### Übung 1: Schüler-Datenbank
1. Erstelle eine Datenbank `schule.db`
2. Erstelle Tabellen: `klassen`, `schueler`, `faecher`, `noten`
3. Achte auf korrekte Normalisierung
4. Füge Testdaten ein
5. Schreibe Abfragen für:
   - Alle Schüler einer Klasse
   - Durchschnittsnote pro Schüler
   - Beste Note pro Fach

### Übung 2: Online-Shop
Erstelle eine normalisierte Datenbank für einen Online-Shop mit:
- Kunden (Name, Email, Adresse)
- Produkte (Name, Preis, Kategorie)
- Bestellungen (Kunde, Produkte, Menge, Datum)

### Übung 3: Quiz-Fragen
Beantworte diese Fragen:

1. Welcher Datentyp ist für ein Geburtsdatum geeignet?
   - [ ] INTEGER
   - [x] TEXT (oder DATE)
   - [ ] REAL

2. Was ist ein Fremdschlüssel?
   - [ ] Ein geheimer Schlüssel
   - [ ] Ein Ersatzschlüssel
   - [x] Ein Verweis auf einen Primärschlüssel in einer anderen Tabelle

3. Was bedeutet 1NF?
   - [x] Keine Listen in Zellen
   - [ ] Nur ein Schlüssel
   - [ ] Keine NULL-Werte

4. Wie findet man NULL-Werte?
   - [ ] WHERE spalte = NULL
   - [x] WHERE spalte IS NULL
   - [ ] WHERE spalte == NULL

5. Was macht GROUP BY?
   - [ ] Sortiert die Ergebnisse
   - [x] Fasst Zeilen mit gleichen Werten zusammen
   - [ ] Verbindet Tabellen

---

## Weiterführende Themen

- **Transaktionen:** Mehrere Änderungen als Einheit (BEGIN, COMMIT, ROLLBACK)
- **Indizes:** Abfragen beschleunigen (CREATE INDEX)
- **Views:** Virtuelle Tabellen für komplexe Abfragen
- **Trigger:** Automatische Aktionen bei Änderungen
- **Python + SQLite:** Datenbanken in Python-Programmen verwenden

---

**Vorherige Einheit:** [04 - Webentwicklung](../04-webentwicklung/README.md)
**Nächste Einheit:** [06 - Netzwerke](../06-netzwerke/README.md)
