# Lerneinheit 5: Datenbanken

## Lernziele

Nach dieser Einheit kannst du:
- Erklären, was eine Datenbank ist
- SQLite verwenden
- Einfache SQL-Abfragen schreiben
- Tabellen erstellen und Daten einfügen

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

## SQLite: Einfache Dateibasierte Datenbank

**SQLite** ist perfekt zum Lernen:
- Keine Installation eines Servers nötig
- Eine Datenbankdatei = Eine Datei
- Wird von vielen Apps verwendet (Firefox, Android, ...)

### SQLite starten

```bash
# Terminal öffnen
sqlite3 ~/uebungen/schule.db
```

Du siehst:
```
SQLite version 3.x.x
sqlite>
```

Beenden: `.quit` oder `Ctrl+D`

## SQL: Structured Query Language

SQL ist die Sprache, um mit Datenbanken zu sprechen.

### Tabelle erstellen (CREATE)

```sql
-- Schüler-Tabelle erstellen
CREATE TABLE schueler (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL,
    klasse TEXT,
    geburtsdatum DATE
);

-- Noten-Tabelle erstellen
CREATE TABLE noten (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    schueler_id INTEGER,
    fach TEXT NOT NULL,
    note REAL,
    datum DATE,
    FOREIGN KEY (schueler_id) REFERENCES schueler(id)
);
```

### Daten einfügen (INSERT)

```sql
-- Schüler hinzufügen
INSERT INTO schueler (vorname, nachname, klasse, geburtsdatum)
VALUES ('Max', 'Mustermann', '9a', '2010-05-15');

INSERT INTO schueler (vorname, nachname, klasse, geburtsdatum)
VALUES ('Anna', 'Schmidt', '9a', '2010-08-22');

INSERT INTO schueler (vorname, nachname, klasse, geburtsdatum)
VALUES ('Tim', 'Weber', '9b', '2010-02-10');

-- Noten hinzufügen
INSERT INTO noten (schueler_id, fach, note, datum)
VALUES (1, 'Mathematik', 2.3, '2025-01-15');

INSERT INTO noten (schueler_id, fach, note, datum)
VALUES (1, 'Deutsch', 1.7, '2025-01-16');

INSERT INTO noten (schueler_id, fach, note, datum)
VALUES (2, 'Mathematik', 1.0, '2025-01-15');
```

### Daten abfragen (SELECT)

```sql
-- Alle Schüler anzeigen
SELECT * FROM schueler;

-- Nur bestimmte Spalten
SELECT vorname, nachname FROM schueler;

-- Mit Bedingung
SELECT * FROM schueler WHERE klasse = '9a';

-- Sortiert
SELECT * FROM schueler ORDER BY nachname;

-- Begrenzte Anzahl
SELECT * FROM schueler LIMIT 5;
```

### Daten aktualisieren (UPDATE)

```sql
-- Klasse eines Schülers ändern
UPDATE schueler
SET klasse = '10a'
WHERE id = 1;
```

### Daten löschen (DELETE)

```sql
-- Einen Schüler löschen
DELETE FROM schueler WHERE id = 3;

-- VORSICHT: Ohne WHERE werden ALLE Zeilen gelöscht!
```

### Tabellen verbinden (JOIN)

```sql
-- Schüler mit ihren Noten anzeigen
SELECT
    schueler.vorname,
    schueler.nachname,
    noten.fach,
    noten.note
FROM schueler
JOIN noten ON schueler.id = noten.schueler_id;
```

### Aggregatfunktionen

```sql
-- Anzahl der Schüler
SELECT COUNT(*) FROM schueler;

-- Durchschnittsnote pro Fach
SELECT fach, AVG(note) as durchschnitt
FROM noten
GROUP BY fach;

-- Beste Note
SELECT MIN(note) FROM noten;
```

## Praktisches Beispiel: Bibliothek

```sql
-- Datenbank erstellen
-- sqlite3 ~/uebungen/bibliothek.db

-- Tabellen erstellen
CREATE TABLE buecher (
    id INTEGER PRIMARY KEY,
    titel TEXT NOT NULL,
    autor TEXT,
    isbn TEXT UNIQUE,
    erschienen INTEGER,
    vorhanden INTEGER DEFAULT 1
);

CREATE TABLE ausleihe (
    id INTEGER PRIMARY KEY,
    buch_id INTEGER,
    schueler_name TEXT,
    ausgeliehen DATE,
    zurueck DATE,
    FOREIGN KEY (buch_id) REFERENCES buecher(id)
);

-- Bücher einfügen
INSERT INTO buecher (titel, autor, isbn, erschienen)
VALUES
    ('Der kleine Prinz', 'Antoine de Saint-Exupéry', '978-3-7306-0753-3', 1943),
    ('Harry Potter 1', 'J.K. Rowling', '978-3-551-35401-3', 1997),
    ('Tschick', 'Wolfgang Herrndorf', '978-3-499-25635-6', 2010);

-- Ausleihe
INSERT INTO ausleihe (buch_id, schueler_name, ausgeliehen)
VALUES (2, 'Max Mustermann', '2025-01-20');

-- Verfügbare Bücher anzeigen
SELECT titel, autor FROM buecher WHERE vorhanden = 1;

-- Wer hat welches Buch?
SELECT
    b.titel,
    a.schueler_name,
    a.ausgeliehen
FROM ausleihe a
JOIN buecher b ON a.buch_id = b.id
WHERE a.zurueck IS NULL;
```

## SQLite-Befehle

| Befehl | Funktion |
|--------|----------|
| `.tables` | Alle Tabellen anzeigen |
| `.schema tabelle` | Struktur einer Tabelle |
| `.mode column` | Schönere Ausgabe |
| `.headers on` | Spaltenüberschriften |
| `.quit` | Beenden |
| `.help` | Hilfe |

```sql
sqlite> .mode column
sqlite> .headers on
sqlite> SELECT * FROM schueler;

id  vorname  nachname    klasse  geburtsdatum
--  -------  ----------  ------  ------------
1   Max      Mustermann  10a     2010-05-15
2   Anna     Schmidt     9a      2010-08-22
```

## Übung: Noten-Datenbank

1. Erstelle eine Datenbank `noten.db`
2. Erstelle Tabellen für Schüler, Fächer und Noten
3. Füge mindestens 5 Schüler ein
4. Füge einige Noten ein
5. Berechne den Durchschnitt pro Schüler

## Quiz

1. Welcher SQL-Befehl fügt neue Daten ein?
   - [ ] ADD
   - [x] INSERT
   - [ ] APPEND

2. Was macht `SELECT * FROM tabelle`?
   - [ ] Löscht alles
   - [x] Zeigt alle Zeilen und Spalten
   - [ ] Erstellt eine Tabelle

3. Welche Aggregatfunktion berechnet den Durchschnitt?
   - [ ] MEAN()
   - [x] AVG()
   - [ ] AVERAGE()

---

**Vorherige Einheit:** [04 - Webentwicklung](../04-webentwicklung/README.md)
**Nächste Einheit:** [06 - Netzwerke](../06-netzwerke/README.md)
