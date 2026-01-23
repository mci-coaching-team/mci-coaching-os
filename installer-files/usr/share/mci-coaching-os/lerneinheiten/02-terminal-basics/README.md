# Lerneinheit 2: Terminal-Basics

## Lernziele

Nach dieser Einheit kannst du:
- Das Terminal sicher öffnen und verwenden
- Durch Verzeichnisse navigieren
- Dateien und Ordner erstellen, kopieren, verschieben und löschen
- Grundlegende Systeminformationen abrufen

## Was ist das Terminal?

Das **Terminal** (auch "Kommandozeile" oder "Shell") ist eine text-basierte
Schnittstelle zu deinem Computer. Statt mit der Maus zu klicken, tippst du
Befehle ein.

### Warum Terminal statt GUI?

| Terminal | Grafische Oberfläche (GUI) |
|----------|---------------------------|
| Schneller für Profis | Einfacher für Einsteiger |
| Automatisierbar | Manuell |
| Funktioniert immer | Kann abstürzen |
| Verwendet wenig Ressourcen | Braucht Grafikkarte |

## Das Terminal öffnen

In KDE Plasma: `Konsole` im Menü suchen oder `Ctrl+Alt+T` drücken.

Du siehst dann so etwas:

```
schueler@mci-workstation:~$
```

Das bedeutet:
- `schueler` = dein Benutzername
- `mci-workstation` = Computername
- `~` = aktuelles Verzeichnis (~ = dein Home-Verzeichnis)
- `$` = normaler Benutzer (# wäre Root/Administrator)

## Die wichtigsten Befehle

### Navigation

| Befehl | Bedeutung | Beispiel |
|--------|-----------|----------|
| `pwd` | Print Working Directory - Wo bin ich? | `pwd` → `/home/schueler` |
| `ls` | List - Zeige Inhalt | `ls -la` |
| `cd` | Change Directory - Verzeichnis wechseln | `cd Dokumente` |

```bash
# Aktuelles Verzeichnis anzeigen
pwd

# Inhalt auflisten
ls

# Detaillierte Liste (auch versteckte Dateien)
ls -la

# In ein Verzeichnis wechseln
cd Dokumente

# Eine Ebene nach oben
cd ..

# Direkt ins Home-Verzeichnis
cd ~

# Ins Root-Verzeichnis
cd /
```

### Dateien und Ordner

| Befehl | Bedeutung | Beispiel |
|--------|-----------|----------|
| `mkdir` | Make Directory - Ordner erstellen | `mkdir projekte` |
| `touch` | Leere Datei erstellen | `touch notiz.txt` |
| `cp` | Copy - Kopieren | `cp datei.txt kopie.txt` |
| `mv` | Move - Verschieben/Umbenennen | `mv alt.txt neu.txt` |
| `rm` | Remove - Löschen | `rm datei.txt` |

```bash
# Ordner erstellen
mkdir mein_projekt

# In den Ordner wechseln
cd mein_projekt

# Leere Datei erstellen
touch README.txt

# Datei kopieren
cp README.txt README_backup.txt

# Datei umbenennen
mv README.txt LIESMICH.txt

# Datei löschen
rm README_backup.txt

# Ordner löschen (VORSICHT!)
rm -r mein_projekt
```

### Dateien anzeigen und bearbeiten

| Befehl | Bedeutung | Beispiel |
|--------|-----------|----------|
| `cat` | Concatenate - Datei ausgeben | `cat datei.txt` |
| `less` | Datei durchblättern | `less lange_datei.txt` |
| `head` | Erste Zeilen anzeigen | `head -10 datei.txt` |
| `tail` | Letzte Zeilen anzeigen | `tail -10 datei.txt` |
| `nano` | Einfacher Texteditor | `nano datei.txt` |

```bash
# Datei anzeigen
cat /etc/os-release

# Lange Datei durchblättern (Beenden mit q)
less /var/log/syslog

# Erste 5 Zeilen
head -5 /etc/passwd

# Letzte 5 Zeilen
tail -5 /etc/passwd

# Datei bearbeiten (Speichern: Ctrl+O, Beenden: Ctrl+X)
nano notizen.txt
```

### Suchen und Filtern

| Befehl | Bedeutung | Beispiel |
|--------|-----------|----------|
| `find` | Dateien suchen | `find . -name "*.txt"` |
| `grep` | Text in Dateien suchen | `grep "Wort" datei.txt` |
| `which` | Programm-Pfad finden | `which python3` |

```bash
# Alle .txt Dateien im aktuellen Ordner finden
find . -name "*.txt"

# Nach "Error" in einer Log-Datei suchen
grep "Error" /var/log/syslog

# Wo ist Python installiert?
which python3
```

### Systeminformationen

| Befehl | Bedeutung |
|--------|-----------|
| `whoami` | Aktueller Benutzer |
| `hostname` | Computername |
| `date` | Datum und Uhrzeit |
| `df -h` | Festplattenplatz |
| `free -h` | Arbeitsspeicher |
| `top` | Laufende Prozesse |

```bash
# Wer bin ich?
whoami

# Wie heißt der Computer?
hostname

# Wie viel Platz ist auf der Festplatte?
df -h

# Wie viel RAM ist frei?
free -h

# Was läuft gerade? (Beenden mit q)
top
```

## Wichtige Tastenkombinationen

| Tastenkombination | Funktion |
|-------------------|----------|
| `Tab` | Automatische Vervollständigung |
| `↑` / `↓` | Vorherige Befehle durchblättern |
| `Ctrl+C` | Aktuellen Befehl abbrechen |
| `Ctrl+L` | Bildschirm löschen (wie `clear`) |
| `Ctrl+D` | Terminal beenden |
| `Ctrl+R` | In Befehlshistorie suchen |

## Übung 1: Navigation

```bash
# 1. Erstelle einen Übungsordner
mkdir ~/uebungen
cd ~/uebungen

# 2. Erstelle Unterordner
mkdir projekt1 projekt2 projekt3

# 3. Liste den Inhalt auf
ls -l

# 4. Wechsle in projekt1
cd projekt1

# 5. Wo bist du jetzt?
pwd

# 6. Gehe zurück zum Übungsordner
cd ..
```

## Übung 2: Dateien erstellen und bearbeiten

```bash
# 1. Erstelle eine Textdatei
cd ~/uebungen/projekt1
nano meine_notiz.txt

# Schreibe etwas hinein, dann Ctrl+O zum Speichern, Ctrl+X zum Beenden

# 2. Zeige den Inhalt an
cat meine_notiz.txt

# 3. Kopiere die Datei
cp meine_notiz.txt ../projekt2/

# 4. Überprüfe
ls ../projekt2/
```

## Übung 3: Systeminformationen sammeln

```bash
# Erstelle einen System-Bericht
cd ~/uebungen

# Leite Ausgaben in eine Datei um
echo "=== SYSTEM-BERICHT ===" > bericht.txt
echo "" >> bericht.txt
echo "Datum: $(date)" >> bericht.txt
echo "Benutzer: $(whoami)" >> bericht.txt
echo "Computer: $(hostname)" >> bericht.txt
echo "" >> bericht.txt
echo "=== Festplattenplatz ===" >> bericht.txt
df -h >> bericht.txt

# Zeige das Ergebnis
cat bericht.txt
```

## Quiz

1. Welcher Befehl zeigt das aktuelle Verzeichnis an?
   - [ ] `cd`
   - [x] `pwd`
   - [ ] `ls`

2. Wie löschst du einen Ordner mit Inhalt?
   - [ ] `rm ordner`
   - [x] `rm -r ordner`
   - [ ] `delete ordner`

3. Was macht `Tab` im Terminal?
   - [ ] Tabelle erstellen
   - [ ] Tab-Zeichen einfügen
   - [x] Automatische Vervollständigung

## Wichtige Warnungen

1. **`rm -rf /`** - NIE AUSFÜHREN! Löscht das gesamte System!
2. Befehle mit `sudo` haben Admin-Rechte - mit Vorsicht verwenden!
3. Immer überprüfen, in welchem Verzeichnis du bist, bevor du löschst!

---

**Vorherige Einheit:** [01 - Linux-Grundlagen](../01-linux-grundlagen/README.md)
**Nächste Einheit:** [03 - Python-Einführung](../03-python-einfuehrung/README.md)
