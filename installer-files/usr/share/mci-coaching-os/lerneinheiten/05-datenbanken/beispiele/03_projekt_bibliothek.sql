-- =============================================================================
-- MCI Coaching OS - Datenbanken Lerneinheit
-- SQL Projekt: Bibliotheksverwaltung
-- =============================================================================
--
-- Ein vollständiges Datenbankprojekt für eine Schulbibliothek.
-- Enthält: Bücher, Benutzer, Ausleihen, Reservierungen
--
-- Ausführen:
--   sqlite3 bibliothek.db < 03_projekt_bibliothek.sql
--
-- Grafische Oberfläche:
--   sqlitebrowser bibliothek.db
--
-- =============================================================================

-- Alte Tabellen löschen (für Neustart)
DROP TABLE IF EXISTS ausleihen;
DROP TABLE IF EXISTS reservierungen;
DROP TABLE IF EXISTS buecher;
DROP TABLE IF EXISTS kategorien;
DROP TABLE IF EXISTS benutzer;

-- ============================================================
-- TABELLEN
-- ============================================================

-- Kategorien für Bücher
CREATE TABLE kategorien (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    beschreibung TEXT
);

-- Bücher
CREATE TABLE buecher (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    isbn TEXT UNIQUE,               -- Internationale Standardbuchnummer
    titel TEXT NOT NULL,
    autor TEXT NOT NULL,
    verlag TEXT,
    erscheinungsjahr INTEGER,
    kategorie_id INTEGER,
    anzahl INTEGER DEFAULT 1,       -- Wie viele Exemplare
    verfuegbar INTEGER DEFAULT 1,   -- Wie viele verfügbar
    standort TEXT,                  -- z.B. "Regal A3"

    FOREIGN KEY (kategorie_id) REFERENCES kategorien(id)
);

-- Benutzer (Schüler und Lehrer)
CREATE TABLE benutzer (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    ausweisnummer TEXT NOT NULL UNIQUE,
    vorname TEXT NOT NULL,
    nachname TEXT NOT NULL,
    email TEXT,
    typ TEXT DEFAULT 'schueler' CHECK(typ IN ('schueler', 'lehrer', 'admin')),
    klasse TEXT,                    -- Nur für Schüler
    registriert_am DATE DEFAULT CURRENT_DATE,
    aktiv INTEGER DEFAULT 1         -- 1 = aktiv, 0 = gesperrt
);

-- Ausleihen
CREATE TABLE ausleihen (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    buch_id INTEGER NOT NULL,
    benutzer_id INTEGER NOT NULL,
    ausgeliehen_am DATE DEFAULT CURRENT_DATE,
    faellig_am DATE,               -- Rückgabedatum
    zurueckgegeben_am DATE,        -- NULL wenn noch ausgeliehen
    verlaengert INTEGER DEFAULT 0,  -- Wie oft verlängert

    FOREIGN KEY (buch_id) REFERENCES buecher(id),
    FOREIGN KEY (benutzer_id) REFERENCES benutzer(id)
);

-- Reservierungen
CREATE TABLE reservierungen (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    buch_id INTEGER NOT NULL,
    benutzer_id INTEGER NOT NULL,
    reserviert_am DATE DEFAULT CURRENT_DATE,
    status TEXT DEFAULT 'aktiv' CHECK(status IN ('aktiv', 'erfuellt', 'storniert')),

    FOREIGN KEY (buch_id) REFERENCES buecher(id),
    FOREIGN KEY (benutzer_id) REFERENCES benutzer(id)
);

-- ============================================================
-- TESTDATEN
-- ============================================================

-- Kategorien
INSERT INTO kategorien (name, beschreibung) VALUES
    ('Informatik', 'Programmierung, Computer, IT'),
    ('Mathematik', 'Algebra, Geometrie, Analysis'),
    ('Naturwissenschaften', 'Physik, Chemie, Biologie'),
    ('Sprachen', 'Deutsch, Englisch, Französisch'),
    ('Belletristik', 'Romane, Erzählungen');

-- Bücher
INSERT INTO buecher (isbn, titel, autor, verlag, erscheinungsjahr, kategorie_id, anzahl, verfuegbar, standort) VALUES
    ('978-3-8362-7800-8', 'Python - Der Grundkurs', 'Michael Kofler', 'Rheinwerk', 2023, 1, 3, 2, 'A1'),
    ('978-3-8362-8745-1', 'Linux - Das umfassende Handbuch', 'Michael Kofler', 'Rheinwerk', 2024, 1, 2, 2, 'A1'),
    ('978-3-8362-7450-5', 'JavaScript - Das umfassende Handbuch', 'Philip Ackermann', 'Rheinwerk', 2021, 1, 2, 1, 'A2'),
    ('978-3-12-732320-8', 'Lambacher Schweizer Mathematik 9', 'Klett', 'Klett', 2020, 2, 5, 4, 'B1'),
    ('978-3-14-121838-8', 'Fokus Physik 9', 'Westermann', 'Westermann', 2019, 3, 4, 3, 'C1'),
    ('978-3-12-803102-2', 'Green Line 5', 'Klett', 'Klett', 2018, 4, 6, 5, 'D1'),
    ('978-3-423-14274-0', 'Die Welle', 'Morton Rhue', 'dtv', 1984, 5, 4, 3, 'E1'),
    ('978-3-446-27079-3', 'Clean Code', 'Robert C. Martin', 'Hanser', 2020, 1, 2, 2, 'A3');

-- Benutzer
INSERT INTO benutzer (ausweisnummer, vorname, nachname, email, typ, klasse) VALUES
    ('S2024001', 'Max', 'Mustermann', 'max.m@schule.de', 'schueler', '9a'),
    ('S2024002', 'Anna', 'Schmidt', 'anna.s@schule.de', 'schueler', '9a'),
    ('S2024003', 'Tim', 'Weber', 'tim.w@schule.de', 'schueler', '9b'),
    ('S2024004', 'Lisa', 'Müller', 'lisa.m@schule.de', 'schueler', '10a'),
    ('L2020001', 'Sabine', 'Fischer', 's.fischer@schule.de', 'lehrer', NULL),
    ('A2015001', 'Admin', 'Bibliothek', 'bibliothek@schule.de', 'admin', NULL);

-- Ausleihen (aktive und abgeschlossene)
INSERT INTO ausleihen (buch_id, benutzer_id, ausgeliehen_am, faellig_am, zurueckgegeben_am) VALUES
    (1, 1, '2024-01-10', '2024-01-24', '2024-01-22'),  -- Max hat Python zurückgegeben
    (3, 1, '2024-01-15', '2024-01-29', NULL),          -- Max hat JavaScript noch
    (7, 2, '2024-01-12', '2024-01-26', NULL),          -- Anna hat Die Welle noch
    (4, 3, '2024-01-08', '2024-01-22', '2024-01-20'),  -- Tim hat Mathe zurückgegeben
    (1, 4, '2024-01-18', '2024-02-01', NULL);          -- Lisa hat Python noch

-- ============================================================
-- NÜTZLICHE VIEWS
-- ============================================================

-- Aktuelle Ausleihen (noch nicht zurückgegeben)
CREATE VIEW aktuelle_ausleihen AS
SELECT
    a.id AS ausleihe_id,
    b.titel,
    b.autor,
    be.vorname || ' ' || be.nachname AS ausgeliehen_von,
    be.klasse,
    a.ausgeliehen_am,
    a.faellig_am,
    CASE
        WHEN date(a.faellig_am) < date('now') THEN 'ÜBERFÄLLIG'
        WHEN date(a.faellig_am) = date('now') THEN 'Heute fällig'
        ELSE 'OK'
    END AS status
FROM ausleihen a
JOIN buecher b ON a.buch_id = b.id
JOIN benutzer be ON a.benutzer_id = be.id
WHERE a.zurueckgegeben_am IS NULL
ORDER BY a.faellig_am;

-- Buchkatalog mit Verfügbarkeit
CREATE VIEW buchkatalog AS
SELECT
    b.id,
    b.isbn,
    b.titel,
    b.autor,
    k.name AS kategorie,
    b.erscheinungsjahr,
    b.anzahl AS gesamt,
    b.verfuegbar,
    b.standort,
    CASE
        WHEN b.verfuegbar > 0 THEN 'Verfügbar'
        ELSE 'Alle ausgeliehen'
    END AS status
FROM buecher b
LEFT JOIN kategorien k ON b.kategorie_id = k.id
ORDER BY b.titel;

-- Benutzerstatistik
CREATE VIEW benutzer_statistik AS
SELECT
    be.ausweisnummer,
    be.vorname || ' ' || be.nachname AS name,
    be.typ,
    COUNT(DISTINCT CASE WHEN a.zurueckgegeben_am IS NULL THEN a.id END) AS aktive_ausleihen,
    COUNT(DISTINCT CASE WHEN a.zurueckgegeben_am IS NOT NULL THEN a.id END) AS abgeschlossene_ausleihen,
    COUNT(DISTINCT a.id) AS gesamt_ausleihen
FROM benutzer be
LEFT JOIN ausleihen a ON be.id = a.benutzer_id
GROUP BY be.id
ORDER BY gesamt_ausleihen DESC;

-- ============================================================
-- BEISPIELABFRAGEN
-- ============================================================

-- Alle verfügbaren Informatik-Bücher
SELECT titel, autor, verfuegbar, standort
FROM buchkatalog
WHERE kategorie = 'Informatik' AND verfuegbar > 0;

-- Wer hat was ausgeliehen?
SELECT * FROM aktuelle_ausleihen;

-- Überfällige Bücher
SELECT * FROM aktuelle_ausleihen WHERE status = 'ÜBERFÄLLIG';

-- Meistausgeliehene Bücher
SELECT
    b.titel,
    b.autor,
    COUNT(a.id) AS ausleihen_gesamt
FROM buecher b
LEFT JOIN ausleihen a ON b.id = a.buch_id
GROUP BY b.id
ORDER BY ausleihen_gesamt DESC
LIMIT 5;

-- Benutzer mit den meisten Ausleihen
SELECT * FROM benutzer_statistik ORDER BY gesamt_ausleihen DESC LIMIT 5;

-- ============================================================
-- PROZEDUREN (als Beispiel-Queries)
-- ============================================================

-- Buch ausleihen (manuell ausführen mit echten Werten)
-- 1. Prüfen ob verfügbar
-- SELECT verfuegbar FROM buecher WHERE id = 1;

-- 2. Ausleihe eintragen
-- INSERT INTO ausleihen (buch_id, benutzer_id, faellig_am)
-- VALUES (1, 1, date('now', '+14 days'));

-- 3. Verfügbarkeit aktualisieren
-- UPDATE buecher SET verfuegbar = verfuegbar - 1 WHERE id = 1;

-- Buch zurückgeben
-- UPDATE ausleihen SET zurueckgegeben_am = date('now') WHERE id = ?;
-- UPDATE buecher SET verfuegbar = verfuegbar + 1 WHERE id = ?;

-- ============================================================
-- ÜBUNGEN
-- ============================================================

-- 1. Füge ein neues Buch deiner Wahl hinzu
-- 2. Registriere dich als neuen Benutzer
-- 3. Leihe dir ein Buch aus
-- 4. Erstelle eine Abfrage: Welche Bücher sind in Kategorie "Informatik"
--    und haben mehr als eine Ausleihe?
-- 5. Erstelle eine View für alle Bücher einer bestimmten Kategorie

-- Tipp: Nutze sqlitebrowser für eine grafische Oberfläche!
