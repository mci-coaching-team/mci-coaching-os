# Abschlussprojekt: Schulbibliotheks-Verwaltung

## Projektübersicht

In diesem Abschlussprojekt wendest du **alle Kenntnisse aus den vorherigen Lerneinheiten** an, um ein vollständiges Schulbibliotheks-Verwaltungssystem zu erstellen.

```
┌─────────────────────────────────────────────────────────────────┐
│                  SCHULBIBLIOTHEKS-SYSTEM                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐          │
│  │   Frontend  │◄──►│   Backend   │◄──►│  Datenbank  │          │
│  │  (HTML/CSS) │    │  (Python)   │    │  (SQLite)   │          │
│  └─────────────┘    └─────────────┘    └─────────────┘          │
│         │                 │                   │                 │
│         └─────────────────┼───────────────────┘                 │
│                           │                                     │
│                    ┌──────▼──────┐                              │
│                    │  Terminal   │                              │
│                    │  (Bash)     │                              │
│                    └─────────────┘                              │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

### Was du bauen wirst

| Komponente | Technologie | Lerneinheit |
|------------|-------------|-------------|
| Projektstruktur | Linux, Bash | 01, 02 |
| Backend-Logik | Python | 03 |
| Datenbank | SQLite | 05 |
| Weboberfläche | HTML, CSS, JavaScript | 04 |
| Netzwerk-API | Python HTTP-Server | 06 |

### Lernziele

Nach diesem Projekt kannst du:
- Ein mehrteiliges Softwareprojekt strukturieren
- Datenbanken entwerfen und mit SQL abfragen
- Ein Python-Backend mit REST-API entwickeln
- Eine Weboberfläche erstellen und mit dem Backend verbinden
- Alles über die Kommandozeile verwalten

---

## Teil 1: Projektstruktur erstellen (Linux & Terminal)

### 1.1 Verzeichnisstruktur anlegen

```bash
# Erstelle das Projektverzeichnis
mkdir -p ~/projekte/bibliothek
cd ~/projekte/bibliothek

# Erstelle die Unterverzeichnisse
mkdir -p backend
mkdir -p frontend/{css,js}
mkdir -p daten
mkdir -p docs

# Zeige die Struktur an
tree .
# Falls tree nicht installiert: ls -la *
```

Ergebnis:
```
bibliothek/
├── backend/        # Python-Code
├── frontend/       # HTML, CSS, JS
│   ├── css/
│   └── js/
├── daten/          # SQLite-Datenbank
└── docs/           # Dokumentation
```

### 1.2 README erstellen

```bash
cat > README.md << 'EOF'
# Schulbibliotheks-Verwaltung

Ein Projekt zum Verwalten von Büchern und Ausleihen.

## Starten

```bash
# Backend starten
cd backend
python3 server.py

# Im Browser öffnen
http://localhost:8080
```

## Autor

Erstellt von: [Dein Name]
Datum: $(date +%d.%m.%Y)
EOF
```

### 1.3 Git-Repository initialisieren (optional)

```bash
cd ~/projekte/bibliothek

# Git initialisieren
git init

# .gitignore erstellen
cat > .gitignore << 'EOF'
# Python
__pycache__/
*.pyc

# Datenbank
*.db

# Editor
.vscode/
*.swp
EOF

# Erster Commit
git add .
git commit -m "Initiales Projekt-Setup"
```

---

## Teil 2: Datenbank entwerfen (SQLite)

### 2.1 Datenbankschema planen

Unsere Bibliothek braucht diese Tabellen:

```
┌─────────────────┐       ┌─────────────────┐       ┌─────────────────┐
│     buecher     │       │    schueler     │       │   ausleihen     │
├─────────────────┤       ├─────────────────┤       ├─────────────────┤
│ id (PK)         │       │ id (PK)         │       │ id (PK)         │
│ titel           │◄──────│ name            │◄──────│ buch_id (FK)    │
│ autor           │       │ klasse          │       │ schueler_id (FK)│
│ isbn            │       │ email           │       │ ausleihdatum    │
│ erscheinungsjahr│       │                 │       │ rueckgabedatum  │
│ verfuegbar      │       │                 │       │ zurueckgegeben  │
└─────────────────┘       └─────────────────┘       └─────────────────┘
```

### 2.2 Datenbank erstellen

Erstelle `backend/datenbank.py`:

```python
#!/usr/bin/env python3
"""
Datenbank-Modul für die Schulbibliothek.
Erstellt und verwaltet die SQLite-Datenbank.
"""

import sqlite3
import os
from datetime import datetime, timedelta

# Pfad zur Datenbank
DB_PFAD = os.path.join(os.path.dirname(__file__), "..", "daten", "bibliothek.db")

def verbinden():
    """Erstellt eine Verbindung zur Datenbank."""
    # Sicherstellen, dass der Ordner existiert
    os.makedirs(os.path.dirname(DB_PFAD), exist_ok=True)
    conn = sqlite3.connect(DB_PFAD)
    conn.row_factory = sqlite3.Row  # Zugriff per Spaltenname
    return conn

def initialisieren():
    """Erstellt die Tabellen, falls sie nicht existieren."""
    conn = verbinden()
    cursor = conn.cursor()

    # Bücher-Tabelle
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS buecher (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            titel TEXT NOT NULL,
            autor TEXT NOT NULL,
            isbn TEXT UNIQUE,
            erscheinungsjahr INTEGER,
            verfuegbar INTEGER DEFAULT 1,
            erstellt_am TEXT DEFAULT CURRENT_TIMESTAMP
        )
    """)

    # Schüler-Tabelle
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS schueler (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            klasse TEXT NOT NULL,
            email TEXT,
            erstellt_am TEXT DEFAULT CURRENT_TIMESTAMP
        )
    """)

    # Ausleihen-Tabelle
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS ausleihen (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            buch_id INTEGER NOT NULL,
            schueler_id INTEGER NOT NULL,
            ausleihdatum TEXT NOT NULL,
            rueckgabedatum TEXT NOT NULL,
            zurueckgegeben INTEGER DEFAULT 0,
            FOREIGN KEY (buch_id) REFERENCES buecher(id),
            FOREIGN KEY (schueler_id) REFERENCES schueler(id)
        )
    """)

    conn.commit()
    conn.close()
    print("Datenbank initialisiert!")

def beispieldaten_einfuegen():
    """Fügt Beispieldaten ein."""
    conn = verbinden()
    cursor = conn.cursor()

    # Beispiel-Bücher
    buecher = [
        ("Der kleine Prinz", "Antoine de Saint-Exupéry", "978-3-15-010830-1", 1943),
        ("Harry Potter und der Stein der Weisen", "J.K. Rowling", "978-3-551-35401-8", 1997),
        ("Die unendliche Geschichte", "Michael Ende", "978-3-522-20260-2", 1979),
        ("Tintenherz", "Cornelia Funke", "978-3-7915-0465-9", 2003),
        ("Momo", "Michael Ende", "978-3-522-20200-8", 1973),
    ]

    cursor.executemany("""
        INSERT OR IGNORE INTO buecher (titel, autor, isbn, erscheinungsjahr)
        VALUES (?, ?, ?, ?)
    """, buecher)

    # Beispiel-Schüler
    schueler = [
        ("Max Mustermann", "10a", "max@schule.de"),
        ("Anna Schmidt", "10a", "anna@schule.de"),
        ("Tim Weber", "9b", "tim@schule.de"),
    ]

    cursor.executemany("""
        INSERT OR IGNORE INTO schueler (name, klasse, email)
        VALUES (?, ?, ?)
    """, schueler)

    conn.commit()
    conn.close()
    print("Beispieldaten eingefügt!")

# Buch-Funktionen
def buch_hinzufuegen(titel, autor, isbn=None, jahr=None):
    """Fügt ein neues Buch hinzu."""
    conn = verbinden()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO buecher (titel, autor, isbn, erscheinungsjahr)
        VALUES (?, ?, ?, ?)
    """, (titel, autor, isbn, jahr))
    buch_id = cursor.lastrowid
    conn.commit()
    conn.close()
    return buch_id

def alle_buecher():
    """Gibt alle Bücher zurück."""
    conn = verbinden()
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM buecher ORDER BY titel")
    buecher = [dict(row) for row in cursor.fetchall()]
    conn.close()
    return buecher

def buch_suchen(suchbegriff):
    """Sucht Bücher nach Titel oder Autor."""
    conn = verbinden()
    cursor = conn.cursor()
    cursor.execute("""
        SELECT * FROM buecher
        WHERE titel LIKE ? OR autor LIKE ?
        ORDER BY titel
    """, (f"%{suchbegriff}%", f"%{suchbegriff}%"))
    buecher = [dict(row) for row in cursor.fetchall()]
    conn.close()
    return buecher

def buch_loeschen(buch_id):
    """Löscht ein Buch."""
    conn = verbinden()
    cursor = conn.cursor()
    cursor.execute("DELETE FROM buecher WHERE id = ?", (buch_id,))
    conn.commit()
    conn.close()

# Schüler-Funktionen
def schueler_hinzufuegen(name, klasse, email=None):
    """Fügt einen neuen Schüler hinzu."""
    conn = verbinden()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO schueler (name, klasse, email)
        VALUES (?, ?, ?)
    """, (name, klasse, email))
    schueler_id = cursor.lastrowid
    conn.commit()
    conn.close()
    return schueler_id

def alle_schueler():
    """Gibt alle Schüler zurück."""
    conn = verbinden()
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM schueler ORDER BY klasse, name")
    schueler = [dict(row) for row in cursor.fetchall()]
    conn.close()
    return schueler

# Ausleihe-Funktionen
def buch_ausleihen(buch_id, schueler_id, tage=14):
    """Leiht ein Buch aus."""
    conn = verbinden()
    cursor = conn.cursor()

    # Prüfen ob Buch verfügbar
    cursor.execute("SELECT verfuegbar FROM buecher WHERE id = ?", (buch_id,))
    buch = cursor.fetchone()
    if not buch or not buch['verfuegbar']:
        conn.close()
        return None, "Buch nicht verfügbar"

    # Ausleihe erstellen
    heute = datetime.now()
    rueckgabe = heute + timedelta(days=tage)

    cursor.execute("""
        INSERT INTO ausleihen (buch_id, schueler_id, ausleihdatum, rueckgabedatum)
        VALUES (?, ?, ?, ?)
    """, (buch_id, schueler_id, heute.strftime("%Y-%m-%d"), rueckgabe.strftime("%Y-%m-%d")))

    # Buch als nicht verfügbar markieren
    cursor.execute("UPDATE buecher SET verfuegbar = 0 WHERE id = ?", (buch_id,))

    ausleihe_id = cursor.lastrowid
    conn.commit()
    conn.close()
    return ausleihe_id, None

def buch_zurueckgeben(ausleihe_id):
    """Gibt ein Buch zurück."""
    conn = verbinden()
    cursor = conn.cursor()

    # Ausleihe finden
    cursor.execute("SELECT buch_id FROM ausleihen WHERE id = ?", (ausleihe_id,))
    ausleihe = cursor.fetchone()
    if not ausleihe:
        conn.close()
        return False, "Ausleihe nicht gefunden"

    # Als zurückgegeben markieren
    cursor.execute("""
        UPDATE ausleihen SET zurueckgegeben = 1 WHERE id = ?
    """, (ausleihe_id,))

    # Buch wieder verfügbar machen
    cursor.execute("""
        UPDATE buecher SET verfuegbar = 1 WHERE id = ?
    """, (ausleihe['buch_id'],))

    conn.commit()
    conn.close()
    return True, None

def aktive_ausleihen():
    """Gibt alle aktiven Ausleihen zurück."""
    conn = verbinden()
    cursor = conn.cursor()
    cursor.execute("""
        SELECT
            a.id,
            b.titel as buch_titel,
            s.name as schueler_name,
            s.klasse,
            a.ausleihdatum,
            a.rueckgabedatum,
            CASE
                WHEN date(a.rueckgabedatum) < date('now') THEN 1
                ELSE 0
            END as ueberfaellig
        FROM ausleihen a
        JOIN buecher b ON a.buch_id = b.id
        JOIN schueler s ON a.schueler_id = s.id
        WHERE a.zurueckgegeben = 0
        ORDER BY a.rueckgabedatum
    """)
    ausleihen = [dict(row) for row in cursor.fetchall()]
    conn.close()
    return ausleihen

def statistik():
    """Gibt Statistiken zurück."""
    conn = verbinden()
    cursor = conn.cursor()

    stats = {}

    cursor.execute("SELECT COUNT(*) FROM buecher")
    stats['buecher_gesamt'] = cursor.fetchone()[0]

    cursor.execute("SELECT COUNT(*) FROM buecher WHERE verfuegbar = 1")
    stats['buecher_verfuegbar'] = cursor.fetchone()[0]

    cursor.execute("SELECT COUNT(*) FROM schueler")
    stats['schueler_gesamt'] = cursor.fetchone()[0]

    cursor.execute("SELECT COUNT(*) FROM ausleihen WHERE zurueckgegeben = 0")
    stats['aktive_ausleihen'] = cursor.fetchone()[0]

    cursor.execute("""
        SELECT COUNT(*) FROM ausleihen
        WHERE zurueckgegeben = 0 AND date(rueckgabedatum) < date('now')
    """)
    stats['ueberfaellige'] = cursor.fetchone()[0]

    conn.close()
    return stats

# Hauptprogramm zum Testen
if __name__ == "__main__":
    initialisieren()
    beispieldaten_einfuegen()

    print("\n=== Alle Bücher ===")
    for buch in alle_buecher():
        status = "✓" if buch['verfuegbar'] else "✗"
        print(f"  [{status}] {buch['titel']} ({buch['autor']})")

    print("\n=== Statistik ===")
    stats = statistik()
    for key, value in stats.items():
        print(f"  {key}: {value}")
```

### 2.3 Datenbank testen

```bash
cd ~/projekte/bibliothek/backend
python3 datenbank.py
```

Erwartete Ausgabe:
```
Datenbank initialisiert!
Beispieldaten eingefügt!

=== Alle Bücher ===
  [✓] Der kleine Prinz (Antoine de Saint-Exupéry)
  [✓] Die unendliche Geschichte (Michael Ende)
  ...

=== Statistik ===
  buecher_gesamt: 5
  buecher_verfuegbar: 5
  ...
```

---

## Teil 3: Backend-API entwickeln (Python & Netzwerk)

### 3.1 HTTP-Server erstellen

Erstelle `backend/server.py`:

```python
#!/usr/bin/env python3
"""
HTTP-Server für die Schulbibliothek.
Stellt eine REST-API bereit.
"""

from http.server import HTTPServer, SimpleHTTPRequestHandler
import json
import os
import urllib.parse
import datenbank

# Port für den Server
PORT = 8080

# Pfad zum Frontend
FRONTEND_PFAD = os.path.join(os.path.dirname(__file__), "..", "frontend")

class BibliothekHandler(SimpleHTTPRequestHandler):
    """Handler für HTTP-Anfragen."""

    def __init__(self, *args, **kwargs):
        # Frontend als Basisverzeichnis
        super().__init__(*args, directory=FRONTEND_PFAD, **kwargs)

    def send_json(self, data, status=200):
        """Sendet eine JSON-Antwort."""
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(json.dumps(data, ensure_ascii=False).encode("utf-8"))

    def parse_query(self):
        """Parst die Query-Parameter."""
        parsed = urllib.parse.urlparse(self.path)
        return dict(urllib.parse.parse_qsl(parsed.query))

    def read_body(self):
        """Liest den Request-Body als JSON."""
        content_length = int(self.headers.get("Content-Length", 0))
        if content_length > 0:
            body = self.rfile.read(content_length).decode("utf-8")
            return json.loads(body)
        return {}

    def do_GET(self):
        """Verarbeitet GET-Anfragen."""
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path

        # API-Endpunkte
        if path == "/api/buecher":
            query = self.parse_query()
            suche = query.get("suche", "")
            if suche:
                buecher = datenbank.buch_suchen(suche)
            else:
                buecher = datenbank.alle_buecher()
            self.send_json({"buecher": buecher})

        elif path == "/api/schueler":
            schueler = datenbank.alle_schueler()
            self.send_json({"schueler": schueler})

        elif path == "/api/ausleihen":
            ausleihen = datenbank.aktive_ausleihen()
            self.send_json({"ausleihen": ausleihen})

        elif path == "/api/statistik":
            stats = datenbank.statistik()
            self.send_json(stats)

        else:
            # Statische Dateien (Frontend)
            super().do_GET()

    def do_POST(self):
        """Verarbeitet POST-Anfragen."""
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path

        try:
            data = self.read_body()

            if path == "/api/buecher":
                buch_id = datenbank.buch_hinzufuegen(
                    titel=data.get("titel"),
                    autor=data.get("autor"),
                    isbn=data.get("isbn"),
                    jahr=data.get("erscheinungsjahr")
                )
                self.send_json({"id": buch_id, "erfolg": True}, 201)

            elif path == "/api/schueler":
                schueler_id = datenbank.schueler_hinzufuegen(
                    name=data.get("name"),
                    klasse=data.get("klasse"),
                    email=data.get("email")
                )
                self.send_json({"id": schueler_id, "erfolg": True}, 201)

            elif path == "/api/ausleihen":
                ausleihe_id, fehler = datenbank.buch_ausleihen(
                    buch_id=data.get("buch_id"),
                    schueler_id=data.get("schueler_id")
                )
                if fehler:
                    self.send_json({"fehler": fehler}, 400)
                else:
                    self.send_json({"id": ausleihe_id, "erfolg": True}, 201)

            elif path == "/api/rueckgabe":
                erfolg, fehler = datenbank.buch_zurueckgeben(data.get("ausleihe_id"))
                if fehler:
                    self.send_json({"fehler": fehler}, 400)
                else:
                    self.send_json({"erfolg": True})

            else:
                self.send_json({"fehler": "Unbekannter Endpunkt"}, 404)

        except Exception as e:
            self.send_json({"fehler": str(e)}, 500)

    def do_DELETE(self):
        """Verarbeitet DELETE-Anfragen."""
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path

        if path.startswith("/api/buecher/"):
            buch_id = int(path.split("/")[-1])
            datenbank.buch_loeschen(buch_id)
            self.send_json({"erfolg": True})
        else:
            self.send_json({"fehler": "Unbekannter Endpunkt"}, 404)

    def do_OPTIONS(self):
        """CORS-Preflight-Anfragen."""
        self.send_response(200)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

def main():
    """Startet den Server."""
    # Datenbank initialisieren
    datenbank.initialisieren()

    # Server starten
    server = HTTPServer(("0.0.0.0", PORT), BibliothekHandler)
    print(f"""
╔═══════════════════════════════════════════════════════╗
║        SCHULBIBLIOTHEK - SERVER GESTARTET             ║
╠═══════════════════════════════════════════════════════╣
║                                                       ║
║  🌐  http://localhost:{PORT}                           ║
║                                                       ║
║  API-Endpunkte:                                       ║
║    GET  /api/buecher      - Alle Bücher               ║
║    GET  /api/schueler     - Alle Schüler              ║
║    GET  /api/ausleihen    - Aktive Ausleihen          ║
║    GET  /api/statistik    - Statistiken               ║
║    POST /api/buecher      - Buch hinzufügen           ║
║    POST /api/ausleihen    - Buch ausleihen            ║
║    POST /api/rueckgabe    - Buch zurückgeben          ║
║                                                       ║
║  Beenden mit Strg+C                                   ║
╚═══════════════════════════════════════════════════════╝
""")

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer beendet.")

if __name__ == "__main__":
    main()
```

### 3.2 API testen

```bash
# Server starten (in einem Terminal)
cd ~/projekte/bibliothek/backend
python3 server.py

# API testen (in einem anderen Terminal)
# Alle Bücher abrufen
curl http://localhost:8080/api/buecher | python3 -m json.tool

# Statistik abrufen
curl http://localhost:8080/api/statistik | python3 -m json.tool

# Neues Buch hinzufügen
curl -X POST http://localhost:8080/api/buecher \
  -H "Content-Type: application/json" \
  -d '{"titel": "1984", "autor": "George Orwell", "erscheinungsjahr": 1949}'
```

---

## Teil 4: Frontend entwickeln (HTML, CSS, JavaScript)

### 4.1 HTML-Grundgerüst

Erstelle `frontend/index.html`:

```html
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Schulbibliothek</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>
    <header>
        <h1>📚 Schulbibliothek</h1>
        <nav>
            <button class="nav-btn active" data-tab="buecher">Bücher</button>
            <button class="nav-btn" data-tab="ausleihen">Ausleihen</button>
            <button class="nav-btn" data-tab="schueler">Schüler</button>
        </nav>
    </header>

    <main>
        <!-- Statistik-Karten -->
        <section class="stats">
            <div class="stat-card">
                <span class="stat-value" id="stat-buecher">-</span>
                <span class="stat-label">Bücher gesamt</span>
            </div>
            <div class="stat-card">
                <span class="stat-value" id="stat-verfuegbar">-</span>
                <span class="stat-label">Verfügbar</span>
            </div>
            <div class="stat-card">
                <span class="stat-value" id="stat-ausgeliehen">-</span>
                <span class="stat-label">Ausgeliehen</span>
            </div>
            <div class="stat-card warning" id="stat-ueberfaellig-card">
                <span class="stat-value" id="stat-ueberfaellig">-</span>
                <span class="stat-label">Überfällig</span>
            </div>
        </section>

        <!-- Tab: Bücher -->
        <section id="tab-buecher" class="tab-content active">
            <div class="toolbar">
                <input type="text" id="suche" placeholder="Suchen nach Titel oder Autor...">
                <button id="btn-neues-buch" class="btn-primary">+ Neues Buch</button>
            </div>

            <table id="buecher-tabelle">
                <thead>
                    <tr>
                        <th>Titel</th>
                        <th>Autor</th>
                        <th>Jahr</th>
                        <th>Status</th>
                        <th>Aktionen</th>
                    </tr>
                </thead>
                <tbody>
                    <!-- Wird per JavaScript gefüllt -->
                </tbody>
            </table>
        </section>

        <!-- Tab: Ausleihen -->
        <section id="tab-ausleihen" class="tab-content">
            <div class="toolbar">
                <button id="btn-neue-ausleihe" class="btn-primary">+ Neue Ausleihe</button>
            </div>

            <table id="ausleihen-tabelle">
                <thead>
                    <tr>
                        <th>Buch</th>
                        <th>Schüler</th>
                        <th>Klasse</th>
                        <th>Ausgeliehen am</th>
                        <th>Rückgabe bis</th>
                        <th>Aktionen</th>
                    </tr>
                </thead>
                <tbody>
                    <!-- Wird per JavaScript gefüllt -->
                </tbody>
            </table>
        </section>

        <!-- Tab: Schüler -->
        <section id="tab-schueler" class="tab-content">
            <div class="toolbar">
                <button id="btn-neuer-schueler" class="btn-primary">+ Neuer Schüler</button>
            </div>

            <table id="schueler-tabelle">
                <thead>
                    <tr>
                        <th>Name</th>
                        <th>Klasse</th>
                        <th>E-Mail</th>
                    </tr>
                </thead>
                <tbody>
                    <!-- Wird per JavaScript gefüllt -->
                </tbody>
            </table>
        </section>
    </main>

    <!-- Modales Dialogfenster -->
    <div id="modal" class="modal">
        <div class="modal-content">
            <span class="modal-close">&times;</span>
            <h2 id="modal-titel">Dialog</h2>
            <form id="modal-form">
                <!-- Dynamischer Inhalt -->
            </form>
        </div>
    </div>

    <footer>
        <p>Schulbibliothek © 2026 | MCI Coaching OS Abschlussprojekt</p>
    </footer>

    <script src="js/app.js"></script>
</body>
</html>
```

### 4.2 CSS-Styling

Erstelle `frontend/css/style.css`:

```css
/* ========================================
   Schulbibliothek - Stylesheet
   ======================================== */

:root {
    --primary: #2563eb;
    --primary-dark: #1d4ed8;
    --success: #22c55e;
    --warning: #eab308;
    --danger: #ef4444;
    --gray-100: #f3f4f6;
    --gray-200: #e5e7eb;
    --gray-600: #4b5563;
    --gray-800: #1f2937;
}

* {
    margin: 0;
    padding: 0;
    box-sizing: border-box;
}

body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    line-height: 1.6;
    color: var(--gray-800);
    background: var(--gray-100);
}

/* Header */
header {
    background: var(--primary);
    color: white;
    padding: 1rem 2rem;
    display: flex;
    justify-content: space-between;
    align-items: center;
}

header h1 {
    font-size: 1.5rem;
}

nav {
    display: flex;
    gap: 0.5rem;
}

.nav-btn {
    background: transparent;
    border: 2px solid white;
    color: white;
    padding: 0.5rem 1rem;
    border-radius: 4px;
    cursor: pointer;
    transition: all 0.2s;
}

.nav-btn:hover,
.nav-btn.active {
    background: white;
    color: var(--primary);
}

/* Main */
main {
    max-width: 1200px;
    margin: 2rem auto;
    padding: 0 1rem;
}

/* Statistik-Karten */
.stats {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
    gap: 1rem;
    margin-bottom: 2rem;
}

.stat-card {
    background: white;
    padding: 1.5rem;
    border-radius: 8px;
    text-align: center;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.stat-value {
    display: block;
    font-size: 2rem;
    font-weight: bold;
    color: var(--primary);
}

.stat-label {
    color: var(--gray-600);
    font-size: 0.875rem;
}

.stat-card.warning .stat-value {
    color: var(--danger);
}

/* Toolbar */
.toolbar {
    display: flex;
    gap: 1rem;
    margin-bottom: 1rem;
}

.toolbar input {
    flex: 1;
    padding: 0.75rem;
    border: 1px solid var(--gray-200);
    border-radius: 4px;
    font-size: 1rem;
}

.btn-primary {
    background: var(--primary);
    color: white;
    border: none;
    padding: 0.75rem 1.5rem;
    border-radius: 4px;
    cursor: pointer;
    font-size: 1rem;
    transition: background 0.2s;
}

.btn-primary:hover {
    background: var(--primary-dark);
}

/* Tabellen */
table {
    width: 100%;
    background: white;
    border-radius: 8px;
    overflow: hidden;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

th, td {
    padding: 1rem;
    text-align: left;
    border-bottom: 1px solid var(--gray-200);
}

th {
    background: var(--gray-100);
    font-weight: 600;
}

tr:hover {
    background: var(--gray-100);
}

.status-verfuegbar {
    color: var(--success);
}

.status-ausgeliehen {
    color: var(--danger);
}

.ueberfaellig {
    background: #fef2f2;
}

.btn-small {
    padding: 0.25rem 0.75rem;
    font-size: 0.875rem;
    border: none;
    border-radius: 4px;
    cursor: pointer;
    margin-right: 0.25rem;
}

.btn-success {
    background: var(--success);
    color: white;
}

.btn-danger {
    background: var(--danger);
    color: white;
}

/* Tabs */
.tab-content {
    display: none;
}

.tab-content.active {
    display: block;
}

/* Modal */
.modal {
    display: none;
    position: fixed;
    top: 0;
    left: 0;
    width: 100%;
    height: 100%;
    background: rgba(0,0,0,0.5);
    justify-content: center;
    align-items: center;
}

.modal.active {
    display: flex;
}

.modal-content {
    background: white;
    padding: 2rem;
    border-radius: 8px;
    width: 100%;
    max-width: 500px;
    position: relative;
}

.modal-close {
    position: absolute;
    top: 1rem;
    right: 1rem;
    font-size: 1.5rem;
    cursor: pointer;
    color: var(--gray-600);
}

.modal-content h2 {
    margin-bottom: 1.5rem;
}

.form-group {
    margin-bottom: 1rem;
}

.form-group label {
    display: block;
    margin-bottom: 0.25rem;
    font-weight: 500;
}

.form-group input,
.form-group select {
    width: 100%;
    padding: 0.75rem;
    border: 1px solid var(--gray-200);
    border-radius: 4px;
    font-size: 1rem;
}

.form-actions {
    display: flex;
    gap: 1rem;
    margin-top: 1.5rem;
}

.form-actions button {
    flex: 1;
}

.btn-secondary {
    background: var(--gray-200);
    color: var(--gray-800);
    border: none;
    padding: 0.75rem;
    border-radius: 4px;
    cursor: pointer;
}

/* Footer */
footer {
    text-align: center;
    padding: 2rem;
    color: var(--gray-600);
}

/* Responsive */
@media (max-width: 768px) {
    header {
        flex-direction: column;
        gap: 1rem;
    }

    .toolbar {
        flex-direction: column;
    }

    table {
        font-size: 0.875rem;
    }

    th, td {
        padding: 0.5rem;
    }
}
```

### 4.3 JavaScript-Logik

Erstelle `frontend/js/app.js`:

```javascript
/**
 * Schulbibliothek - JavaScript
 * Verbindet das Frontend mit der Backend-API.
 */

// API-Basis-URL
const API_URL = '/api';

// ========================================
// API-Funktionen
// ========================================

async function apiFetch(endpoint, options = {}) {
    try {
        const response = await fetch(`${API_URL}${endpoint}`, {
            ...options,
            headers: {
                'Content-Type': 'application/json',
                ...options.headers
            }
        });
        return await response.json();
    } catch (error) {
        console.error('API-Fehler:', error);
        return { fehler: error.message };
    }
}

// ========================================
// Daten laden
// ========================================

async function ladeStatistik() {
    const stats = await apiFetch('/statistik');

    document.getElementById('stat-buecher').textContent = stats.buecher_gesamt || 0;
    document.getElementById('stat-verfuegbar').textContent = stats.buecher_verfuegbar || 0;
    document.getElementById('stat-ausgeliehen').textContent = stats.aktive_ausleihen || 0;
    document.getElementById('stat-ueberfaellig').textContent = stats.ueberfaellige || 0;

    // Überfällig-Karte hervorheben
    const card = document.getElementById('stat-ueberfaellig-card');
    if (stats.ueberfaellige > 0) {
        card.classList.add('warning');
    } else {
        card.classList.remove('warning');
    }
}

async function ladeBuecher(suche = '') {
    const url = suche ? `/buecher?suche=${encodeURIComponent(suche)}` : '/buecher';
    const data = await apiFetch(url);
    const tbody = document.querySelector('#buecher-tabelle tbody');

    tbody.innerHTML = data.buecher?.map(buch => `
        <tr>
            <td><strong>${buch.titel}</strong></td>
            <td>${buch.autor}</td>
            <td>${buch.erscheinungsjahr || '-'}</td>
            <td class="${buch.verfuegbar ? 'status-verfuegbar' : 'status-ausgeliehen'}">
                ${buch.verfuegbar ? '✓ Verfügbar' : '✗ Ausgeliehen'}
            </td>
            <td>
                ${buch.verfuegbar ?
                    `<button class="btn-small btn-success" onclick="zeigeAusleiheDialog(${buch.id}, '${buch.titel}')">Ausleihen</button>` :
                    ''
                }
                <button class="btn-small btn-danger" onclick="buchLoeschen(${buch.id})">Löschen</button>
            </td>
        </tr>
    `).join('') || '<tr><td colspan="5">Keine Bücher gefunden</td></tr>';
}

async function ladeAusleihen() {
    const data = await apiFetch('/ausleihen');
    const tbody = document.querySelector('#ausleihen-tabelle tbody');

    tbody.innerHTML = data.ausleihen?.map(a => `
        <tr class="${a.ueberfaellig ? 'ueberfaellig' : ''}">
            <td><strong>${a.buch_titel}</strong></td>
            <td>${a.schueler_name}</td>
            <td>${a.klasse}</td>
            <td>${formatDatum(a.ausleihdatum)}</td>
            <td>
                ${formatDatum(a.rueckgabedatum)}
                ${a.ueberfaellig ? ' ⚠️' : ''}
            </td>
            <td>
                <button class="btn-small btn-success" onclick="buchZurueckgeben(${a.id})">
                    Zurückgeben
                </button>
            </td>
        </tr>
    `).join('') || '<tr><td colspan="6">Keine aktiven Ausleihen</td></tr>';
}

async function ladeSchueler() {
    const data = await apiFetch('/schueler');
    const tbody = document.querySelector('#schueler-tabelle tbody');

    tbody.innerHTML = data.schueler?.map(s => `
        <tr>
            <td><strong>${s.name}</strong></td>
            <td>${s.klasse}</td>
            <td>${s.email || '-'}</td>
        </tr>
    `).join('') || '<tr><td colspan="3">Keine Schüler gefunden</td></tr>';
}

// ========================================
// Aktionen
// ========================================

async function buchLoeschen(id) {
    if (!confirm('Buch wirklich löschen?')) return;

    const result = await apiFetch(`/buecher/${id}`, { method: 'DELETE' });
    if (result.erfolg) {
        ladeBuecher();
        ladeStatistik();
    }
}

async function buchZurueckgeben(ausleiheId) {
    const result = await apiFetch('/rueckgabe', {
        method: 'POST',
        body: JSON.stringify({ ausleihe_id: ausleiheId })
    });

    if (result.erfolg) {
        ladeAusleihen();
        ladeBuecher();
        ladeStatistik();
    } else {
        alert(result.fehler || 'Fehler bei der Rückgabe');
    }
}

// ========================================
// Modal-Dialoge
// ========================================

const modal = document.getElementById('modal');
const modalTitel = document.getElementById('modal-titel');
const modalForm = document.getElementById('modal-form');

function zeigeModal(titel, inhalt) {
    modalTitel.textContent = titel;
    modalForm.innerHTML = inhalt;
    modal.classList.add('active');
}

function schliesseModal() {
    modal.classList.remove('active');
}

function zeigeBuchDialog() {
    zeigeModal('Neues Buch hinzufügen', `
        <div class="form-group">
            <label for="titel">Titel *</label>
            <input type="text" id="titel" required>
        </div>
        <div class="form-group">
            <label for="autor">Autor *</label>
            <input type="text" id="autor" required>
        </div>
        <div class="form-group">
            <label for="isbn">ISBN</label>
            <input type="text" id="isbn">
        </div>
        <div class="form-group">
            <label for="jahr">Erscheinungsjahr</label>
            <input type="number" id="jahr" min="1900" max="2100">
        </div>
        <div class="form-actions">
            <button type="button" class="btn-secondary" onclick="schliesseModal()">Abbrechen</button>
            <button type="submit" class="btn-primary">Speichern</button>
        </div>
    `);

    modalForm.onsubmit = async (e) => {
        e.preventDefault();
        const result = await apiFetch('/buecher', {
            method: 'POST',
            body: JSON.stringify({
                titel: document.getElementById('titel').value,
                autor: document.getElementById('autor').value,
                isbn: document.getElementById('isbn').value || null,
                erscheinungsjahr: parseInt(document.getElementById('jahr').value) || null
            })
        });

        if (result.erfolg) {
            schliesseModal();
            ladeBuecher();
            ladeStatistik();
        }
    };
}

async function zeigeAusleiheDialog(buchId, buchTitel) {
    const data = await apiFetch('/schueler');

    zeigeModal(`"${buchTitel}" ausleihen`, `
        <div class="form-group">
            <label for="schueler">Schüler auswählen *</label>
            <select id="schueler" required>
                <option value="">-- Bitte wählen --</option>
                ${data.schueler?.map(s =>
                    `<option value="${s.id}">${s.name} (${s.klasse})</option>`
                ).join('')}
            </select>
        </div>
        <input type="hidden" id="buch-id" value="${buchId}">
        <div class="form-actions">
            <button type="button" class="btn-secondary" onclick="schliesseModal()">Abbrechen</button>
            <button type="submit" class="btn-primary">Ausleihen</button>
        </div>
    `);

    modalForm.onsubmit = async (e) => {
        e.preventDefault();
        const result = await apiFetch('/ausleihen', {
            method: 'POST',
            body: JSON.stringify({
                buch_id: parseInt(document.getElementById('buch-id').value),
                schueler_id: parseInt(document.getElementById('schueler').value)
            })
        });

        if (result.erfolg) {
            schliesseModal();
            ladeBuecher();
            ladeAusleihen();
            ladeStatistik();
        } else {
            alert(result.fehler || 'Fehler bei der Ausleihe');
        }
    };
}

function zeigeSchuelerDialog() {
    zeigeModal('Neuen Schüler hinzufügen', `
        <div class="form-group">
            <label for="name">Name *</label>
            <input type="text" id="name" required>
        </div>
        <div class="form-group">
            <label for="klasse">Klasse *</label>
            <input type="text" id="klasse" placeholder="z.B. 10a" required>
        </div>
        <div class="form-group">
            <label for="email">E-Mail</label>
            <input type="email" id="email">
        </div>
        <div class="form-actions">
            <button type="button" class="btn-secondary" onclick="schliesseModal()">Abbrechen</button>
            <button type="submit" class="btn-primary">Speichern</button>
        </div>
    `);

    modalForm.onsubmit = async (e) => {
        e.preventDefault();
        const result = await apiFetch('/schueler', {
            method: 'POST',
            body: JSON.stringify({
                name: document.getElementById('name').value,
                klasse: document.getElementById('klasse').value,
                email: document.getElementById('email').value || null
            })
        });

        if (result.erfolg) {
            schliesseModal();
            ladeSchueler();
        }
    };
}

// ========================================
// Hilfsfunktionen
// ========================================

function formatDatum(isoString) {
    if (!isoString) return '-';
    const [jahr, monat, tag] = isoString.split('-');
    return `${tag}.${monat}.${jahr}`;
}

// ========================================
// Event-Listener
// ========================================

document.addEventListener('DOMContentLoaded', () => {
    // Initiales Laden
    ladeStatistik();
    ladeBuecher();
    ladeAusleihen();
    ladeSchueler();

    // Tab-Navigation
    document.querySelectorAll('.nav-btn').forEach(btn => {
        btn.addEventListener('click', () => {
            // Buttons aktualisieren
            document.querySelectorAll('.nav-btn').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');

            // Tabs umschalten
            const tabId = btn.dataset.tab;
            document.querySelectorAll('.tab-content').forEach(tab => {
                tab.classList.remove('active');
            });
            document.getElementById(`tab-${tabId}`).classList.add('active');
        });
    });

    // Suche
    document.getElementById('suche').addEventListener('input', (e) => {
        ladeBuecher(e.target.value);
    });

    // Buttons
    document.getElementById('btn-neues-buch').addEventListener('click', zeigeBuchDialog);
    document.getElementById('btn-neuer-schueler').addEventListener('click', zeigeSchuelerDialog);
    document.getElementById('btn-neue-ausleihe').addEventListener('click', () => {
        alert('Bitte wähle ein Buch aus der Bücherliste und klicke auf "Ausleihen".');
    });

    // Modal schließen
    document.querySelector('.modal-close').addEventListener('click', schliesseModal);
    modal.addEventListener('click', (e) => {
        if (e.target === modal) schliesseModal();
    });
});
```

---

## Teil 5: Projekt starten und testen

### 5.1 Alles starten

```bash
# In das Projektverzeichnis wechseln
cd ~/projekte/bibliothek

# Beispieldaten einfügen (einmalig)
cd backend
python3 -c "import datenbank; datenbank.initialisieren(); datenbank.beispieldaten_einfuegen()"

# Server starten
python3 server.py
```

### 5.2 Im Browser öffnen

Öffne deinen Browser und gehe zu:
```
http://localhost:8080
```

### 5.3 Funktionen testen

1. **Statistik prüfen** - Die Karten sollten die Anzahl der Bücher zeigen
2. **Bücher durchsuchen** - Gib "Harry" in die Suche ein
3. **Neues Buch hinzufügen** - Klicke auf "+ Neues Buch"
4. **Buch ausleihen** - Klicke bei einem Buch auf "Ausleihen"
5. **Ausleihen-Tab** - Wechsle zum Tab und sieh die aktiven Ausleihen
6. **Buch zurückgeben** - Klicke auf "Zurückgeben"

---

## Erweiterungsideen

### Für Fortgeschrittene

1. **Authentifizierung**
   - Login-System für Bibliothekare
   - Passwort-Verschlüsselung mit hashlib

2. **Mahnwesen**
   - Automatische E-Mail bei überfälligen Büchern
   - smtplib für E-Mail-Versand

3. **Barcode-Scanner**
   - ISBN per Webcam scannen
   - pyzbar Bibliothek

4. **Export-Funktionen**
   - PDF-Bericht generieren
   - CSV-Export für Excel

5. **Responsive Design**
   - Mobile-freundliche Oberfläche
   - Touch-Gesten

6. **Datensicherung**
   - Automatisches Backup der Datenbank
   - Export/Import-Funktion

---

## Projektstruktur (Endergebnis)

```
bibliothek/
├── backend/
│   ├── datenbank.py      # SQLite-Datenbankzugriff
│   └── server.py         # HTTP-Server mit REST-API
├── frontend/
│   ├── index.html        # HTML-Struktur
│   ├── css/
│   │   └── style.css     # Styling
│   └── js/
│       └── app.js        # JavaScript-Logik
├── daten/
│   └── bibliothek.db     # SQLite-Datenbank (wird erstellt)
├── docs/
│   └── (Dokumentation)
├── .gitignore
└── README.md
```

---

## Reflexion

Nach Abschluss dieses Projekts hast du:

1. **Linux-Kenntnisse** angewendet:
   - Verzeichnisse erstellt mit `mkdir`
   - Dateien bearbeitet mit `nano` oder `cat`
   - Git für Versionskontrolle genutzt

2. **Terminal-Befehle** genutzt:
   - Python-Skripte ausgeführt
   - curl für API-Tests verwendet
   - Server gestartet und gestoppt

3. **Python-Programmierung** gemeistert:
   - Funktionen und Module erstellt
   - Mit Datenbanken gearbeitet
   - HTTP-Server programmiert

4. **Webentwicklung** praktiziert:
   - HTML-Struktur aufgebaut
   - CSS für modernes Design verwendet
   - JavaScript für Interaktivität geschrieben

5. **Datenbanken** verstanden:
   - Tabellen mit Beziehungen entworfen
   - SQL-Abfragen geschrieben
   - CRUD-Operationen implementiert

6. **Netzwerke** kennengelernt:
   - REST-API verstanden (GET, POST, DELETE)
   - JSON als Datenformat verwendet
   - HTTP-Server betrieben

---

**Herzlichen Glückwunsch!** 🎉

Du hast alle Lerneinheiten abgeschlossen und ein vollständiges Softwareprojekt erstellt!

---

**Vorherige Einheit:** [06 - Netzwerke](../06-netzwerke/README.md)
