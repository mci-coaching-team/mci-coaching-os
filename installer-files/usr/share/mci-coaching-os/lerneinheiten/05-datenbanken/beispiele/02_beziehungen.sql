-- =============================================================================
-- MCI Coaching OS - Datenbanken Lerneinheit
-- SQL Beispiel 2: Beziehungen zwischen Tabellen
-- =============================================================================
--
-- In echten Datenbanken sind Daten über mehrere Tabellen verteilt.
-- Diese sind durch "Beziehungen" (Relations) miteinander verbunden.
--
-- Ausführen:
--   sqlite3 schulverwaltung.db < 02_beziehungen.sql
--
-- =============================================================================

-- ============================================================
-- TABELLEN ERSTELLEN
-- ============================================================

-- Tabelle für Klassen
CREATE TABLE IF NOT EXISTS klassen (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,      -- z.B. "9a", "10b"
    raum TEXT,                       -- Klassenraum
    klassenlehrer TEXT
);

-- Tabelle für Fächer
CREATE TABLE IF NOT EXISTS faecher (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    kuerzel TEXT NOT NULL           -- z.B. "Ma", "De", "Inf"
);

-- Tabelle für Schüler (mit Fremdschlüssel zur Klasse)
CREATE TABLE IF NOT EXISTS schueler (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL,
    geburtsdatum DATE,

    -- Fremdschlüssel: Verweist auf die Klassen-Tabelle
    klasse_id INTEGER,
    FOREIGN KEY (klasse_id) REFERENCES klassen(id)
);

-- Tabelle für Noten (Verbindungstabelle)
CREATE TABLE IF NOT EXISTS noten (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    schueler_id INTEGER NOT NULL,
    fach_id INTEGER NOT NULL,
    note INTEGER NOT NULL CHECK(note >= 1 AND note <= 6),
    datum DATE DEFAULT CURRENT_DATE,
    art TEXT DEFAULT 'Klassenarbeit',  -- Klassenarbeit, Test, Mündlich

    FOREIGN KEY (schueler_id) REFERENCES schueler(id),
    FOREIGN KEY (fach_id) REFERENCES faecher(id)
);

-- ============================================================
-- DATEN EINFÜGEN
-- ============================================================

-- Klassen
INSERT INTO klassen (name, raum, klassenlehrer) VALUES
    ('9a', 'R101', 'Frau Schmidt'),
    ('9b', 'R102', 'Herr Weber'),
    ('10a', 'R201', 'Frau Müller');

-- Fächer
INSERT INTO faecher (name, kuerzel) VALUES
    ('Mathematik', 'Ma'),
    ('Deutsch', 'De'),
    ('Englisch', 'En'),
    ('Informatik', 'Inf'),
    ('Physik', 'Ph');

-- Schüler (mit Verweis auf Klasse)
INSERT INTO schueler (vorname, nachname, geburtsdatum, klasse_id) VALUES
    ('Max', 'Mustermann', '2009-03-15', 1),    -- Klasse 9a
    ('Anna', 'Schmidt', '2009-07-22', 1),      -- Klasse 9a
    ('Tim', 'Weber', '2009-01-10', 2),         -- Klasse 9b
    ('Lisa', 'Müller', '2008-11-30', 3),       -- Klasse 10a
    ('Jonas', 'Fischer', '2009-05-05', 1);     -- Klasse 9a

-- Noten
INSERT INTO noten (schueler_id, fach_id, note, art) VALUES
    (1, 1, 2, 'Klassenarbeit'),  -- Max, Mathe, 2
    (1, 2, 3, 'Klassenarbeit'),  -- Max, Deutsch, 3
    (1, 4, 1, 'Klassenarbeit'),  -- Max, Informatik, 1
    (2, 1, 1, 'Klassenarbeit'),  -- Anna, Mathe, 1
    (2, 2, 2, 'Klassenarbeit'),  -- Anna, Deutsch, 2
    (3, 1, 3, 'Klassenarbeit'),  -- Tim, Mathe, 3
    (3, 4, 2, 'Test'),           -- Tim, Informatik, 2
    (4, 1, 2, 'Klassenarbeit'),  -- Lisa, Mathe, 2
    (4, 5, 1, 'Klassenarbeit');  -- Lisa, Physik, 1

-- ============================================================
-- JOIN - TABELLEN VERBINDEN
-- ============================================================

-- Einfacher JOIN: Schüler mit ihrer Klasse
SELECT
    s.vorname,
    s.nachname,
    k.name AS klasse,
    k.klassenlehrer
FROM schueler s
JOIN klassen k ON s.klasse_id = k.id;

-- Alle Noten eines Schülers mit Fachnamen
SELECT
    s.vorname,
    s.nachname,
    f.name AS fach,
    n.note,
    n.art
FROM noten n
JOIN schueler s ON n.schueler_id = s.id
JOIN faecher f ON n.fach_id = f.id
WHERE s.vorname = 'Max';

-- Notenspiegel: Alle Noten mit Schüler und Fach
SELECT
    s.vorname || ' ' || s.nachname AS schueler,
    k.name AS klasse,
    f.kuerzel AS fach,
    n.note
FROM noten n
JOIN schueler s ON n.schueler_id = s.id
JOIN klassen k ON s.klasse_id = k.id
JOIN faecher f ON n.fach_id = f.id
ORDER BY s.nachname, f.name;

-- ============================================================
-- KOMPLEXERE ABFRAGEN
-- ============================================================

-- Durchschnittsnote pro Schüler
SELECT
    s.vorname,
    s.nachname,
    ROUND(AVG(n.note), 2) AS durchschnitt,
    COUNT(n.note) AS anzahl_noten
FROM schueler s
LEFT JOIN noten n ON s.id = n.schueler_id
GROUP BY s.id
ORDER BY durchschnitt;

-- Durchschnittsnote pro Fach
SELECT
    f.name AS fach,
    ROUND(AVG(n.note), 2) AS durchschnitt,
    COUNT(n.note) AS anzahl
FROM faecher f
LEFT JOIN noten n ON f.id = n.fach_id
GROUP BY f.id
ORDER BY durchschnitt;

-- Klassenbeste (bester Durchschnitt pro Klasse)
SELECT
    k.name AS klasse,
    s.vorname || ' ' || s.nachname AS schueler,
    ROUND(AVG(n.note), 2) AS durchschnitt
FROM schueler s
JOIN klassen k ON s.klasse_id = k.id
JOIN noten n ON s.id = n.schueler_id
GROUP BY s.id
HAVING AVG(n.note) = (
    SELECT MIN(avg_note)
    FROM (
        SELECT AVG(n2.note) as avg_note
        FROM schueler s2
        JOIN noten n2 ON s2.id = n2.schueler_id
        WHERE s2.klasse_id = s.klasse_id
        GROUP BY s2.id
    )
);

-- ============================================================
-- VIEWS (GESPEICHERTE ABFRAGEN)
-- ============================================================

-- Eine View ist wie eine virtuelle Tabelle
CREATE VIEW IF NOT EXISTS schueler_uebersicht AS
SELECT
    s.id,
    s.vorname,
    s.nachname,
    k.name AS klasse,
    k.klassenlehrer,
    ROUND(AVG(n.note), 2) AS durchschnitt
FROM schueler s
JOIN klassen k ON s.klasse_id = k.id
LEFT JOIN noten n ON s.id = n.schueler_id
GROUP BY s.id;

-- View benutzen wie normale Tabelle
SELECT * FROM schueler_uebersicht;

-- ============================================================
-- ÜBUNG
-- ============================================================

-- 1. Füge ein neues Fach "Sport" hinzu
-- 2. Trage Noten für alle Schüler in Sport ein
-- 3. Erstelle eine Abfrage: Welcher Schüler hat die beste Note in Informatik?
-- 4. Erstelle eine View für den Notenspiegel einer bestimmten Klasse

-- Lösungen probieren:
-- INSERT INTO faecher (name, kuerzel) VALUES ('Sport', 'Sp');
