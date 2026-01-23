# Lerneinheit 1: Linux-Grundlagen

## Lernziele

Nach dieser Einheit kannst du:
- Erklären, was Linux ist und woher es kommt
- Die Unterschiede zwischen Linux und anderen Betriebssystemen nennen
- Die wichtigsten Linux-Distributionen kennen
- Die grundlegende Struktur des Dateisystems verstehen

## Was ist Linux?

Linux ist ein **Betriebssystem** - also die Software, die deinen Computer
zum Laufen bringt. Ohne Betriebssystem wäre dein Computer nur ein teurer
Briefbeschwerer!

### Geschichte

- **1991**: Linus Torvalds, ein finnischer Student, beginnt Linux als Hobby
- Der Name "Linux" = Linus + Unix (ein älteres Betriebssystem)
- Heute läuft Linux auf Milliarden von Geräten: Smartphones (Android),
  Server, Supercomputer, Smart-TVs und natürlich Desktop-PCs

### Warum Linux?

| Vorteil | Erklärung |
|---------|-----------|
| **Kostenlos** | Du musst nichts bezahlen |
| **Open Source** | Der Quellcode ist frei verfügbar |
| **Sicher** | Weniger Viren und Malware |
| **Stabil** | Läuft oft jahrelang ohne Neustart |
| **Anpassbar** | Du kannst alles ändern |

## Linux vs. Windows vs. macOS

```
┌─────────────────────────────────────────────────────────┐
│                    Betriebssysteme                       │
├───────────────┬─────────────────┬───────────────────────┤
│    Linux      │    Windows      │       macOS           │
├───────────────┼─────────────────┼───────────────────────┤
│ Open Source   │ Proprietär      │ Proprietär            │
│ Kostenlos     │ Kostenpflichtig │ Nur auf Apple-Geräten │
│ Sehr sicher   │ Viren-anfällig  │ Relativ sicher        │
│ Terminal-     │ GUI-            │ Beides                │
│ orientiert    │ orientiert      │                       │
└───────────────┴─────────────────┴───────────────────────┘
```

## Was sind Distributionen?

Eine **Distribution** (kurz: "Distro") ist Linux + zusätzliche Software,
fertig zum Installieren. Es gibt hunderte davon!

### Bekannte Distributionen

- **Debian** - Die Basis für MCI Coaching OS. Sehr stabil und frei.
- **Ubuntu** - Beliebt für Einsteiger, basiert auf Debian
- **Fedora** - Für Fortgeschrittene, sehr aktuell
- **Arch Linux** - Für Experten, vollständig anpassbar

## Das Linux-Dateisystem

Anders als Windows (C:, D:) hat Linux **einen** Verzeichnisbaum:

```
/                    # Wurzel (Root) - alles beginnt hier
├── home/            # Benutzerverzeichnisse
│   └── schueler/    # Dein persönlicher Ordner
├── etc/             # Systemkonfiguration
├── usr/             # Programme und Daten
│   ├── bin/         # Ausführbare Programme
│   └── share/       # Gemeinsame Daten (z.B. diese Lerneinheiten!)
├── var/             # Variable Daten (Logs, Datenbanken)
└── tmp/             # Temporäre Dateien
```

### Wichtig zu merken

- `/` ist die Wurzel (nicht C:\)
- Pfade verwenden `/` statt `\`
- Linux unterscheidet Groß-/Kleinschreibung: `Datei.txt` ≠ `datei.txt`

## Übung 1: Dein System erkunden

Öffne ein Terminal und führe diese Befehle aus:

```bash
# Welche Linux-Version läuft?
cat /etc/os-release

# Wie heißt dein Computer?
hostname

# Wer bist du?
whoami

# Wo bist du gerade?
pwd
```

## Übung 2: Verzeichnisse erkunden

```bash
# Gehe in dein Home-Verzeichnis
cd ~

# Zeige den Inhalt an
ls -la

# Gehe zum Root-Verzeichnis
cd /

# Zeige die obersten Verzeichnisse
ls -l
```

## Quiz

1. Wer hat Linux erfunden?
   - [ ] Bill Gates
   - [x] Linus Torvalds
   - [ ] Steve Jobs

2. Was bedeutet "Open Source"?
   - [ ] Das Programm ist geöffnet
   - [x] Der Quellcode ist frei verfügbar
   - [ ] Das Programm hat offene Fenster

3. Was ist das Wurzelverzeichnis in Linux?
   - [ ] C:\
   - [ ] /home
   - [x] /

## Weiterführende Ressourcen

- [Linux Journey](https://linuxjourney.com/) - Interaktiver Linux-Kurs
- [Debian-Handbuch](https://www.debian.org/doc/) - Offizielle Dokumentation

---

**Nächste Einheit:** [02 - Terminal-Basics](../02-terminal-basics/README.md)
