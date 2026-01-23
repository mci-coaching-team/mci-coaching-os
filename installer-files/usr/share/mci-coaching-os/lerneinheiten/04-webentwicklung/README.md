# Lerneinheit 4: Webentwicklung

## Lernziele

Nach dieser Einheit kannst du:
- Die Grundlagen von HTML verstehen
- Einfache Webseiten erstellen
- CSS für Styling verwenden
- Grundlegende JavaScript-Konzepte anwenden

## Wie funktioniert das Web?

```
┌──────────┐     HTTP-Anfrage      ┌──────────┐
│  Browser │ ──────────────────────▶│  Server  │
│ (Client) │ ◀────────────────────  │          │
└──────────┘     HTML/CSS/JS       └──────────┘
```

Drei Sprachen für Webseiten:
- **HTML** - Struktur (Was ist auf der Seite?)
- **CSS** - Aussehen (Wie sieht es aus?)
- **JavaScript** - Verhalten (Was passiert bei Klicks?)

## HTML: Struktur einer Webseite

Erstelle `index.html`:

```html
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Meine erste Webseite</title>
</head>
<body>
    <h1>Willkommen!</h1>
    <p>Das ist meine erste Webseite.</p>
</body>
</html>
```

### Wichtige HTML-Tags

| Tag | Bedeutung | Beispiel |
|-----|-----------|----------|
| `<h1>` - `<h6>` | Überschriften | `<h1>Titel</h1>` |
| `<p>` | Absatz | `<p>Text...</p>` |
| `<a>` | Link | `<a href="url">Klick</a>` |
| `<img>` | Bild | `<img src="bild.jpg" alt="Beschreibung">` |
| `<ul>/<ol>` | Listen | `<ul><li>Punkt</li></ul>` |
| `<div>` | Container | `<div>Inhalt</div>` |

### Beispiel: Steckbrief

```html
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <title>Mein Steckbrief</title>
</head>
<body>
    <h1>Max Mustermann</h1>

    <h2>Über mich</h2>
    <p>Ich bin Schüler und lerne gerade Webentwicklung.</p>

    <h2>Meine Hobbys</h2>
    <ul>
        <li>Programmieren</li>
        <li>Gaming</li>
        <li>Musik</li>
    </ul>

    <h2>Kontakt</h2>
    <p>E-Mail: <a href="mailto:max@example.com">max@example.com</a></p>
</body>
</html>
```

## CSS: Styling

CSS macht Webseiten schön. Du kannst es:
1. Im `<style>`-Tag im Head
2. In einer separaten `.css`-Datei
3. Direkt im HTML-Element (nicht empfohlen)

### Beispiel mit eingebettetem CSS

```html
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <title>Styled Seite</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            background-color: #f0f0f0;
            margin: 40px;
        }

        h1 {
            color: #1a5fb4;  /* MCI Blau */
            border-bottom: 2px solid #1a5fb4;
        }

        p {
            line-height: 1.6;
        }

        .highlight {
            background-color: yellow;
            padding: 5px;
        }

        #wichtig {
            font-weight: bold;
            color: red;
        }
    </style>
</head>
<body>
    <h1>Gestylte Webseite</h1>
    <p>Ein normaler Absatz mit Text.</p>
    <p class="highlight">Ein hervorgehobener Absatz.</p>
    <p id="wichtig">Eine wichtige Nachricht!</p>
</body>
</html>
```

### CSS-Selektoren

| Selektor | Auswahl |
|----------|---------|
| `element` | Alle Elemente dieses Typs |
| `.klasse` | Alle Elemente mit dieser Klasse |
| `#id` | Das Element mit dieser ID |

## JavaScript: Interaktivität

JavaScript macht Webseiten interaktiv:

```html
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <title>JavaScript Demo</title>
</head>
<body>
    <h1>JavaScript Beispiel</h1>

    <button onclick="gruss()">Klick mich!</button>

    <p id="ausgabe"></p>

    <script>
        function gruss() {
            let name = prompt("Wie heißt du?");
            document.getElementById("ausgabe").textContent =
                "Hallo, " + name + "!";
        }
    </script>
</body>
</html>
```

## Übung: Einfache Webseite erstellen

Erstelle einen Ordner und eine vollständige Webseite:

```bash
mkdir ~/uebungen/meine-webseite
cd ~/uebungen/meine-webseite
```

Erstelle `index.html`, `style.css` und `script.js`.

### index.html
```html
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <title>MCI Schüler-Seite</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>
    <header>
        <h1>Meine Schulseite</h1>
    </header>

    <main>
        <section>
            <h2>Willkommen</h2>
            <p>Das ist meine erste richtige Webseite!</p>
        </section>

        <section>
            <h2>Counter</h2>
            <p>Klicks: <span id="counter">0</span></p>
            <button onclick="increment()">+1</button>
            <button onclick="reset()">Reset</button>
        </section>
    </main>

    <footer>
        <p>&copy; 2025 MCI Coaching OS</p>
    </footer>

    <script src="script.js"></script>
</body>
</html>
```

### style.css
```css
* {
    margin: 0;
    padding: 0;
    box-sizing: border-box;
}

body {
    font-family: 'Segoe UI', sans-serif;
    line-height: 1.6;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    min-height: 100vh;
}

header {
    background: #1a5fb4;
    color: white;
    padding: 20px;
    text-align: center;
}

main {
    max-width: 800px;
    margin: 20px auto;
    padding: 20px;
    background: white;
    border-radius: 10px;
    box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
}

section {
    margin-bottom: 20px;
}

button {
    background: #1a5fb4;
    color: white;
    border: none;
    padding: 10px 20px;
    border-radius: 5px;
    cursor: pointer;
    margin: 5px;
}

button:hover {
    background: #1557a0;
}

footer {
    text-align: center;
    padding: 20px;
    color: white;
}
```

### script.js
```javascript
let count = 0;

function increment() {
    count++;
    updateDisplay();
}

function reset() {
    count = 0;
    updateDisplay();
}

function updateDisplay() {
    document.getElementById('counter').textContent = count;
}
```

### Webseite testen

```bash
# Mit Firefox öffnen
firefox index.html &
```

## Quiz

1. Was bedeutet HTML?
   - [ ] Hyper Text Making Language
   - [x] Hyper Text Markup Language
   - [ ] High Tech Modern Language

2. Welcher CSS-Selektor wählt Elemente mit `class="box"` aus?
   - [ ] `#box`
   - [x] `.box`
   - [ ] `box`

3. Welche Sprache macht Webseiten interaktiv?
   - [ ] HTML
   - [ ] CSS
   - [x] JavaScript

---

**Vorherige Einheit:** [03 - Python-Einführung](../03-python-einfuehrung/README.md)
**Nächste Einheit:** [05 - Datenbanken](../05-datenbanken/README.md)
