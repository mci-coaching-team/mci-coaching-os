-- =============================================================================
-- MCI Coaching OS - Datenbanken Lerneinheit
-- SQL Beispiel 1: Erste Schritte mit SQLite
-- =============================================================================
--
-- SQLite ist eine einfache, dateibasierte Datenbank - perfekt zum Lernen!
--
-- Ausführen:
--   1. Terminal öffnen
--   2. sqlite3 schule.db < 01_erste_schritte.sql
--
-- Oder interaktiv:
--   1. sqlite3 schule.db
--   2. .read 01_erste_schritte.sql
--
-- =============================================================================

-- ============================================================
-- TABELLE ERSTELLEN
-- ============================================================

-- CREATE TABLE erstellt eine neue Tabelle
-- Jede Spalte hat einen Namen und einen Datentyp

CREATE TABLE IF NOT EXISTS schueler (
    -- PRIMARY KEY = Eindeutige ID für jeden Datensatz
    -- AUTOINCREMENT = ID wird automatisch hochgezählt
    id INTEGER PRIMARY KEY AUTOINCREMENT,

    -- TEXT = Zeichenkette
    -- NOT NULL = Darf nicht leer sein
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL,

    -- INTEGER = Ganze Zahl
    alter INTEGER,

    -- TEXT mit Standardwert
    klasse TEXT DEFAULT '9a',

    -- REAL = Kommazahl
    notenschnitt REAL
);

-- ============================================================
-- DATEN EINFÜGEN (INSERT)
-- ============================================================

-- Einzelnen Datensatz einfügen
INSERT INTO schueler (vorname, nachname, alter, klasse, notenschnitt)
VALUES ('Max', 'Mustermann', 15, '9a', 2.3);

-- Mehrere Datensätze auf einmal
INSERT INTO schueler (vorname, nachname, alter, klasse, notenschnitt)
VALUES
    ('Anna', 'Schmidt', 14, '9a', 1.7),
    ('Tim', 'Weber', 15, '9b', 2.1),
    ('Lisa', 'Müller', 16, '10a', 1.5),
    ('Jonas', 'Fischer', 15, '9a', 2.8),
    ('Emma', 'Becker', 14, '9b', 1.9),
    ('Lukas', 'Hoffmann', 16, '10a', 2.4),
    ('Sophie', 'Schäfer', 15, '9b', 1.6);

-- ============================================================
-- DATEN ABFRAGEN (SELECT)
-- ============================================================

-- Alle Spalten aller Schüler
SELECT * FROM schueler;

-- Nur bestimmte Spalten
SELECT vorname, nachname, klasse FROM schueler;

-- Mit Bedingung (WHERE)
SELECT * FROM schueler WHERE klasse = '9a';

-- Mehrere Bedingungen (AND/OR)
SELECT * FROM schueler WHERE klasse = '9a' AND notenschnitt < 2.0;

-- Sortieren (ORDER BY)
SELECT * FROM schueler ORDER BY nachname ASC;  -- A-Z
SELECT * FROM schueler ORDER BY notenschnitt ASC;  -- Beste zuerst

-- Begrenzen (LIMIT)
SELECT * FROM schueler ORDER BY notenschnitt ASC LIMIT 3;  -- Top 3

-- ============================================================
-- DATEN ÄNDERN (UPDATE)
-- ============================================================

-- Einen Datensatz ändern
UPDATE schueler
SET notenschnitt = 2.0
WHERE vorname = 'Max' AND nachname = 'Mustermann';

-- Mehrere Datensätze ändern
UPDATE schueler
SET klasse = '10a'
WHERE alter >= 16;

-- ============================================================
-- DATEN LÖSCHEN (DELETE)
-- ============================================================

-- Einen Datensatz löschen (VORSICHT!)
-- DELETE FROM schueler WHERE id = 1;

-- Alle Datensätze löschen (SEHR VORSICHTIG!)
-- DELETE FROM schueler;

-- ============================================================
-- AGGREGATFUNKTIONEN
-- ============================================================

-- Anzahl der Schüler
SELECT COUNT(*) AS anzahl FROM schueler;

-- Durchschnittlicher Notenschnitt
SELECT AVG(notenschnitt) AS durchschnitt FROM schueler;

-- Bester und schlechtester Notenschnitt
SELECT MIN(notenschnitt) AS beste, MAX(notenschnitt) AS schlechteste FROM schueler;

-- Gruppieren (GROUP BY)
SELECT klasse, COUNT(*) AS anzahl, AVG(notenschnitt) AS schnitt
FROM schueler
GROUP BY klasse;

-- ============================================================
-- ÜBUNG
-- ============================================================

-- 1. Füge dich selbst als Schüler hinzu
-- 2. Finde alle Schüler mit Notenschnitt unter 2.0
-- 3. Berechne den Durchschnitt pro Klasse
-- 4. Finde den ältesten Schüler

-- Hilfsbefehle:
-- .tables        - Zeigt alle Tabellen
-- .schema        - Zeigt Tabellenstruktur
-- .quit          - SQLite beenden
