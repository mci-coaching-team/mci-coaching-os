#!/usr/bin/env python3
# =============================================================================
# MCI COACHING OS - Willkommens-Assistent
# =============================================================================
# Dieser Assistent begrüßt neue Benutzer und führt sie durch die
# verfügbaren Lerneinheiten.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# Ausführen:
#   python3 /usr/share/mci-coaching-os/welcome-wizard.py
#
# Autostart einrichten:
#   Kopiere welcome-wizard.desktop nach ~/.config/autostart/
# =============================================================================

import os
import sys
import subprocess
from pathlib import Path

# Prüfen ob PyQt6 oder tkinter verfügbar ist
try:
    from PyQt6.QtWidgets import (
        QApplication, QWizard, QWizardPage, QLabel, QVBoxLayout,
        QHBoxLayout, QPushButton, QCheckBox, QListWidget, QListWidgetItem,
        QMessageBox, QProgressBar
    )
    from PyQt6.QtCore import Qt
    from PyQt6.QtGui import QFont, QPixmap
    USE_QT = True
except ImportError:
    USE_QT = False
    import tkinter as tk
    from tkinter import ttk, messagebox

# =============================================================================
# KONFIGURATION
# =============================================================================

LERNEINHEITEN_PFAD = Path("/usr/share/mci-coaching-os/lerneinheiten")
MARKER_DATEI = Path.home() / ".config" / "mci-coaching-os" / "wizard-completed"

LERNEINHEITEN = [
    {
        "id": "01-linux-grundlagen",
        "titel": "Linux Grundlagen",
        "beschreibung": "Lerne die Basis: Was ist Linux? Wie funktioniert das Dateisystem?",
        "icon": "🐧"
    },
    {
        "id": "02-terminal-basics",
        "titel": "Terminal Basics",
        "beschreibung": "Befehle im Terminal ausführen - die Macht der Kommandozeile!",
        "icon": "💻"
    },
    {
        "id": "03-python-einfuehrung",
        "titel": "Python Einführung",
        "beschreibung": "Programmieren lernen mit Python - einfach und mächtig!",
        "icon": "🐍"
    },
    {
        "id": "04-webentwicklung",
        "titel": "Webentwicklung",
        "beschreibung": "HTML, CSS und JavaScript - erstelle eigene Webseiten!",
        "icon": "🌐"
    },
    {
        "id": "05-datenbanken",
        "titel": "Datenbanken",
        "beschreibung": "SQL und SQLite - wie Apps Daten speichern und verwalten.",
        "icon": "🗃️"
    },
    {
        "id": "06-netzwerke",
        "titel": "Netzwerke",
        "beschreibung": "Wie das Internet funktioniert - IP, DNS, HTTP und mehr!",
        "icon": "🔗"
    }
]

# =============================================================================
# QT6 VERSION
# =============================================================================

if USE_QT:
    class WillkommensSeite(QWizardPage):
        def __init__(self):
            super().__init__()
            self.setTitle("Willkommen bei MCI Coaching OS!")

            layout = QVBoxLayout()

            # Begrüßungstext
            label = QLabel("""
                <h2>Hallo und herzlich willkommen! 👋</h2>
                <p>Du verwendest jetzt <b>MCI Coaching OS</b> - ein Linux-System,
                das speziell für das Lernen von Informatik entwickelt wurde.</p>

                <p>Dieser Assistent zeigt dir, was alles auf dich wartet:</p>
                <ul>
                    <li>📚 Interaktive Lerneinheiten</li>
                    <li>💻 Programmierbeispiele zum Ausprobieren</li>
                    <li>🛠️ Professionelle Entwicklungswerkzeuge</li>
                </ul>

                <p><i>Klicke auf "Weiter" um zu beginnen!</i></p>
            """)
            label.setWordWrap(True)
            layout.addWidget(label)

            self.setLayout(layout)

    class LerneinheitenSeite(QWizardPage):
        def __init__(self):
            super().__init__()
            self.setTitle("Deine Lerneinheiten")
            self.setSubTitle("Diese Themen warten auf dich:")

            layout = QVBoxLayout()

            self.liste = QListWidget()
            self.liste.setStyleSheet("""
                QListWidget {
                    font-size: 14px;
                    border: 1px solid #ccc;
                    border-radius: 5px;
                }
                QListWidget::item {
                    padding: 10px;
                    border-bottom: 1px solid #eee;
                }
                QListWidget::item:hover {
                    background-color: #f0f0f0;
                }
            """)

            for le in LERNEINHEITEN:
                item = QListWidgetItem(f"{le['icon']} {le['titel']}")
                item.setToolTip(le['beschreibung'])
                self.liste.addItem(item)

            layout.addWidget(self.liste)

            # Info-Label
            info = QLabel("""
                <p><b>Tipp:</b> Alle Lerneinheiten findest du im Dateimanager unter:</p>
                <code>/usr/share/mci-coaching-os/lerneinheiten/</code>

                <p>Oder öffne ein Terminal und tippe:</p>
                <code>cd /usr/share/mci-coaching-os/lerneinheiten && ls</code>
            """)
            info.setWordWrap(True)
            layout.addWidget(info)

            self.setLayout(layout)

    class WerkzeugeSeite(QWizardPage):
        def __init__(self):
            super().__init__()
            self.setTitle("Deine Werkzeuge")
            self.setSubTitle("Diese Programme sind bereits installiert:")

            layout = QVBoxLayout()

            werkzeuge = QLabel("""
                <h3>📝 Editoren & IDEs</h3>
                <ul>
                    <li><b>Geany</b> - Leichter Editor für Einsteiger</li>
                    <li><b>IDLE</b> - Python-Lernumgebung</li>
                </ul>

                <h3>🌐 Browser</h3>
                <ul>
                    <li><b>Firefox</b> - Datenschutzfreundlicher Browser</li>
                    <li><b>Chromium</b> - Für Webentwicklung</li>
                </ul>

                <h3>🗃️ Datenbanken</h3>
                <ul>
                    <li><b>SQLite Browser</b> - Grafische Datenbankverwaltung</li>
                </ul>

                <h3>📊 Office</h3>
                <ul>
                    <li><b>LibreOffice</b> - Textverarbeitung, Tabellen, Präsentationen</li>
                </ul>

                <h3>🎨 Grafik</h3>
                <ul>
                    <li><b>GIMP</b> - Bildbearbeitung</li>
                    <li><b>Inkscape</b> - Vektorgrafik</li>
                </ul>
            """)
            werkzeuge.setWordWrap(True)
            layout.addWidget(werkzeuge)

            self.setLayout(layout)

    class TippsSeite(QWizardPage):
        def __init__(self):
            super().__init__()
            self.setTitle("Tipps für den Start")
            self.setSubTitle("So holst du das Beste aus MCI Coaching OS heraus:")

            layout = QVBoxLayout()

            tipps = QLabel("""
                <h3>🚀 Erste Schritte</h3>
                <ol>
                    <li>Öffne den <b>Dateimanager</b> (Dolphin) und erkunde dein System</li>
                    <li>Starte das <b>Terminal</b> (Konsole) und probiere erste Befehle</li>
                    <li>Öffne die <b>Lerneinheiten</b> und beginne mit Linux Grundlagen</li>
                </ol>

                <h3>⌨️ Wichtige Tastenkürzel</h3>
                <ul>
                    <li><b>Strg+Alt+T</b> - Terminal öffnen</li>
                    <li><b>Strg+C</b> - Programm im Terminal abbrechen</li>
                    <li><b>Tab</b> - Autovervollständigung im Terminal</li>
                    <li><b>↑/↓</b> - Durch Befehlshistorie blättern</li>
                </ul>

                <h3>❓ Hilfe bekommen</h3>
                <ul>
                    <li><b>man befehl</b> - Handbuch für einen Befehl</li>
                    <li><b>befehl --help</b> - Kurzanleitung</li>
                    <li>Frag deinen Lehrer oder Mitschüler!</li>
                </ul>
            """)
            tipps.setWordWrap(True)
            layout.addWidget(tipps)

            # Checkbox für "Nicht mehr anzeigen"
            self.nicht_mehr_zeigen = QCheckBox("Diesen Assistenten beim nächsten Start nicht mehr anzeigen")
            self.nicht_mehr_zeigen.setChecked(True)
            layout.addWidget(self.nicht_mehr_zeigen)

            self.setLayout(layout)

    class WillkommensAssistent(QWizard):
        def __init__(self):
            super().__init__()
            self.setWindowTitle("MCI Coaching OS - Willkommen!")
            self.setWizardStyle(QWizard.WizardStyle.ModernStyle)
            self.setMinimumSize(600, 500)

            # Seiten hinzufügen
            self.willkommen = WillkommensSeite()
            self.lerneinheiten = LerneinheitenSeite()
            self.werkzeuge = WerkzeugeSeite()
            self.tipps = TippsSeite()

            self.addPage(self.willkommen)
            self.addPage(self.lerneinheiten)
            self.addPage(self.werkzeuge)
            self.addPage(self.tipps)

            # Buttons umbenennen
            self.setButtonText(QWizard.WizardButton.NextButton, "Weiter →")
            self.setButtonText(QWizard.WizardButton.BackButton, "← Zurück")
            self.setButtonText(QWizard.WizardButton.FinishButton, "Los geht's! 🚀")
            self.setButtonText(QWizard.WizardButton.CancelButton, "Später")

            self.finished.connect(self.on_finish)

        def on_finish(self, result):
            if result == QWizard.DialogCode.Accepted:
                if self.tipps.nicht_mehr_zeigen.isChecked():
                    self.markiere_als_fertig()

                # Dateimanager mit Lerneinheiten öffnen
                try:
                    subprocess.Popen(["dolphin", str(LERNEINHEITEN_PFAD)])
                except FileNotFoundError:
                    subprocess.Popen(["xdg-open", str(LERNEINHEITEN_PFAD)])

        def markiere_als_fertig(self):
            MARKER_DATEI.parent.mkdir(parents=True, exist_ok=True)
            MARKER_DATEI.touch()

# =============================================================================
# TKINTER FALLBACK VERSION
# =============================================================================

else:
    class TkWillkommensAssistent:
        def __init__(self):
            self.root = tk.Tk()
            self.root.title("MCI Coaching OS - Willkommen!")
            self.root.geometry("600x500")
            self.root.resizable(False, False)

            self.aktuelle_seite = 0
            self.seiten = [
                self.seite_willkommen,
                self.seite_lerneinheiten,
                self.seite_werkzeuge,
                self.seite_tipps
            ]

            self.nicht_mehr_zeigen = tk.BooleanVar(value=True)

            # Hauptframe
            self.main_frame = ttk.Frame(self.root, padding=20)
            self.main_frame.pack(fill=tk.BOTH, expand=True)

            # Inhalt-Frame
            self.inhalt_frame = ttk.Frame(self.main_frame)
            self.inhalt_frame.pack(fill=tk.BOTH, expand=True)

            # Navigation
            self.nav_frame = ttk.Frame(self.main_frame)
            self.nav_frame.pack(fill=tk.X, pady=(20, 0))

            self.btn_zurueck = ttk.Button(self.nav_frame, text="← Zurück", command=self.zurueck)
            self.btn_zurueck.pack(side=tk.LEFT)

            self.btn_weiter = ttk.Button(self.nav_frame, text="Weiter →", command=self.weiter)
            self.btn_weiter.pack(side=tk.RIGHT)

            self.zeige_seite()

        def zeige_seite(self):
            # Alten Inhalt löschen
            for widget in self.inhalt_frame.winfo_children():
                widget.destroy()

            # Neue Seite anzeigen
            self.seiten[self.aktuelle_seite]()

            # Buttons aktualisieren
            self.btn_zurueck.config(state=tk.NORMAL if self.aktuelle_seite > 0 else tk.DISABLED)

            if self.aktuelle_seite == len(self.seiten) - 1:
                self.btn_weiter.config(text="Los geht's! 🚀", command=self.fertig)
            else:
                self.btn_weiter.config(text="Weiter →", command=self.weiter)

        def seite_willkommen(self):
            ttk.Label(self.inhalt_frame, text="Willkommen bei MCI Coaching OS!",
                     font=('Helvetica', 18, 'bold')).pack(pady=20)

            text = """
Hallo und herzlich willkommen! 👋

Du verwendest jetzt MCI Coaching OS - ein Linux-System,
das speziell für das Lernen von Informatik entwickelt wurde.

Dieser Assistent zeigt dir, was alles auf dich wartet:

  📚 Interaktive Lerneinheiten
  💻 Programmierbeispiele zum Ausprobieren
  🛠️ Professionelle Entwicklungswerkzeuge

Klicke auf "Weiter" um zu beginnen!
            """
            ttk.Label(self.inhalt_frame, text=text, justify=tk.LEFT).pack(pady=10)

        def seite_lerneinheiten(self):
            ttk.Label(self.inhalt_frame, text="Deine Lerneinheiten",
                     font=('Helvetica', 16, 'bold')).pack(pady=10)
            ttk.Label(self.inhalt_frame, text="Diese Themen warten auf dich:").pack()

            liste_frame = ttk.Frame(self.inhalt_frame)
            liste_frame.pack(fill=tk.BOTH, expand=True, pady=10)

            for le in LERNEINHEITEN:
                frame = ttk.Frame(liste_frame)
                frame.pack(fill=tk.X, pady=5)
                ttk.Label(frame, text=f"{le['icon']} {le['titel']}",
                         font=('Helvetica', 12, 'bold')).pack(anchor=tk.W)
                ttk.Label(frame, text=f"   {le['beschreibung']}").pack(anchor=tk.W)

        def seite_werkzeuge(self):
            ttk.Label(self.inhalt_frame, text="Deine Werkzeuge",
                     font=('Helvetica', 16, 'bold')).pack(pady=10)

            text = """
📝 Editoren & IDEs
   • Geany - Leichter Editor für Einsteiger
   • IDLE - Python-Lernumgebung

🌐 Browser
   • Firefox - Datenschutzfreundlicher Browser
   • Chromium - Für Webentwicklung

🗃️ Datenbanken
   • SQLite Browser - Grafische Datenbankverwaltung

📊 Office
   • LibreOffice - Textverarbeitung, Tabellen, Präsentationen

🎨 Grafik
   • GIMP - Bildbearbeitung
   • Inkscape - Vektorgrafik
            """
            ttk.Label(self.inhalt_frame, text=text, justify=tk.LEFT).pack(pady=10)

        def seite_tipps(self):
            ttk.Label(self.inhalt_frame, text="Tipps für den Start",
                     font=('Helvetica', 16, 'bold')).pack(pady=10)

            text = """
🚀 Erste Schritte
  1. Öffne den Dateimanager und erkunde dein System
  2. Starte das Terminal und probiere erste Befehle
  3. Öffne die Lerneinheiten und beginne mit Linux Grundlagen

⌨️ Wichtige Tastenkürzel
   • Strg+Alt+T - Terminal öffnen
   • Strg+C - Programm im Terminal abbrechen
   • Tab - Autovervollständigung im Terminal

❓ Hilfe bekommen
   • man befehl - Handbuch für einen Befehl
   • befehl --help - Kurzanleitung
   • Frag deinen Lehrer oder Mitschüler!
            """
            ttk.Label(self.inhalt_frame, text=text, justify=tk.LEFT).pack(pady=10)

            ttk.Checkbutton(self.inhalt_frame,
                           text="Diesen Assistenten beim nächsten Start nicht mehr anzeigen",
                           variable=self.nicht_mehr_zeigen).pack(pady=20)

        def weiter(self):
            if self.aktuelle_seite < len(self.seiten) - 1:
                self.aktuelle_seite += 1
                self.zeige_seite()

        def zurueck(self):
            if self.aktuelle_seite > 0:
                self.aktuelle_seite -= 1
                self.zeige_seite()

        def fertig(self):
            if self.nicht_mehr_zeigen.get():
                MARKER_DATEI.parent.mkdir(parents=True, exist_ok=True)
                MARKER_DATEI.touch()

            # Dateimanager öffnen
            try:
                subprocess.Popen(["dolphin", str(LERNEINHEITEN_PFAD)])
            except FileNotFoundError:
                try:
                    subprocess.Popen(["xdg-open", str(LERNEINHEITEN_PFAD)])
                except:
                    pass

            self.root.destroy()

        def run(self):
            self.root.mainloop()

# =============================================================================
# HAUPTPROGRAMM
# =============================================================================

def main():
    # Prüfen ob bereits abgeschlossen
    if MARKER_DATEI.exists():
        # Kann mit --force trotzdem gestartet werden
        if "--force" not in sys.argv:
            print("Willkommens-Assistent wurde bereits abgeschlossen.")
            print("Starte mit --force um ihn erneut anzuzeigen.")
            return

    # Prüfen ob Lerneinheiten existieren
    if not LERNEINHEITEN_PFAD.exists():
        print(f"Warnung: Lerneinheiten nicht gefunden unter {LERNEINHEITEN_PFAD}")

    # Assistent starten
    if USE_QT:
        app = QApplication(sys.argv)
        wizard = WillkommensAssistent()
        wizard.show()
        sys.exit(app.exec())
    else:
        app = TkWillkommensAssistent()
        app.run()

if __name__ == "__main__":
    main()
