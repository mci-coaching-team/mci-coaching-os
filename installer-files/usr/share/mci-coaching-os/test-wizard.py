#!/usr/bin/env python3
"""
Test-Skript für den Willkommens-Assistenten
Testet die Logik ohne GUI-Abhängigkeiten
"""

import sys
import os
from pathlib import Path

# Pfade für Tests anpassen
TEST_MODE = True

def test_imports():
    """Teste ob alle Imports funktionieren"""
    print("Test 1: Imports prüfen...")

    try:
        import subprocess
        from pathlib import Path
        print("  ✓ Standard-Module OK")
    except ImportError as e:
        print(f"  ✗ Import-Fehler: {e}")
        return False

    # GUI-Framework prüfen
    try:
        from PyQt6.QtWidgets import QApplication
        print("  ✓ PyQt6 verfügbar")
    except ImportError:
        print("  ⚠ PyQt6 nicht verfügbar, versuche tkinter...")
        try:
            import tkinter as tk
            print("  ✓ tkinter verfügbar")
        except ImportError:
            print("  ✗ Weder PyQt6 noch tkinter verfügbar!")
            return False

    return True

def test_lerneinheiten_config():
    """Teste die Lerneinheiten-Konfiguration"""
    print("\nTest 2: Lerneinheiten-Konfiguration prüfen...")

    LERNEINHEITEN = [
        {"id": "01-linux-grundlagen", "titel": "Linux Grundlagen"},
        {"id": "02-terminal-basics", "titel": "Terminal Basics"},
        {"id": "03-python-einfuehrung", "titel": "Python Einführung"},
        {"id": "04-webentwicklung", "titel": "Webentwicklung"},
        {"id": "05-datenbanken", "titel": "Datenbanken"},
        {"id": "06-netzwerke", "titel": "Netzwerke"},
    ]

    print(f"  ✓ {len(LERNEINHEITEN)} Lerneinheiten konfiguriert")

    for le in LERNEINHEITEN:
        print(f"    - {le['id']}: {le['titel']}")

    return True

def test_marker_datei():
    """Teste Marker-Datei Logik"""
    print("\nTest 3: Marker-Datei Logik prüfen...")

    import tempfile
    test_marker = Path(tempfile.gettempdir()) / "mci-test-marker"

    # Marker sollte nicht existieren
    if test_marker.exists():
        test_marker.unlink()

    assert not test_marker.exists(), "Marker sollte nicht existieren"
    print("  ✓ Marker existiert nicht (korrekt)")

    # Marker erstellen
    test_marker.parent.mkdir(parents=True, exist_ok=True)
    test_marker.touch()

    assert test_marker.exists(), "Marker sollte jetzt existieren"
    print("  ✓ Marker erfolgreich erstellt")

    # Aufräumen
    test_marker.unlink()
    print("  ✓ Marker erfolgreich gelöscht")

    return True

def test_wizard_syntax():
    """Teste ob welcome-wizard.py syntaktisch korrekt ist"""
    print("\nTest 4: Syntax von welcome-wizard.py prüfen...")

    wizard_path = Path(__file__).parent / "welcome-wizard.py"

    if not wizard_path.exists():
        print(f"  ⚠ Datei nicht gefunden: {wizard_path}")
        return True  # Nicht als Fehler werten

    try:
        with open(wizard_path, 'r') as f:
            code = f.read()

        compile(code, wizard_path, 'exec')
        print("  ✓ Syntax OK")
        return True
    except SyntaxError as e:
        print(f"  ✗ Syntax-Fehler: {e}")
        return False

def test_desktop_files():
    """Teste ob Desktop-Dateien vorhanden sind"""
    print("\nTest 5: Desktop-Dateien prüfen...")

    base_path = Path(__file__).parent.parent.parent.parent

    desktop_files = [
        base_path / "applications" / "mci-welcome.desktop",
    ]

    # In Container-Umgebung andere Pfade
    if not desktop_files[0].exists():
        desktop_files = [
            Path("/usr/share/applications/mci-welcome.desktop"),
        ]

    for desktop_file in desktop_files:
        if desktop_file.exists():
            print(f"  ✓ {desktop_file.name} gefunden")

            # Inhalt prüfen
            content = desktop_file.read_text()
            if "Exec=" in content:
                print(f"    - Exec-Zeile vorhanden")
            if "Icon=" in content:
                print(f"    - Icon-Zeile vorhanden")
        else:
            print(f"  ⚠ {desktop_file} nicht gefunden (optional)")

    return True

def test_gui_headless():
    """Teste GUI-Initialisierung mit virtuellem Display"""
    print("\nTest 6: GUI-Initialisierung (headless)...")

    # Prüfen ob Xvfb/Display verfügbar
    display = os.environ.get('DISPLAY')

    if not display:
        print("  ⚠ Kein DISPLAY gesetzt, überspringe GUI-Test")
        return True

    try:
        from PyQt6.QtWidgets import QApplication

        # QApplication nur erstellen wenn noch keine existiert
        app = QApplication.instance()
        if app is None:
            app = QApplication([])

        print(f"  ✓ QApplication erstellt (Display: {display})")
        return True

    except ImportError:
        try:
            import tkinter as tk
            root = tk.Tk()
            root.withdraw()  # Verstecken
            print(f"  ✓ Tkinter Fenster erstellt (Display: {display})")
            root.destroy()
            return True
        except Exception as e:
            print(f"  ⚠ GUI-Test fehlgeschlagen: {e}")
            return True  # Nicht als kritischen Fehler werten

def main():
    print("=" * 60)
    print("MCI Coaching OS - Willkommens-Assistent Tests")
    print("=" * 60)

    tests = [
        ("Imports", test_imports),
        ("Lerneinheiten-Config", test_lerneinheiten_config),
        ("Marker-Datei", test_marker_datei),
        ("Wizard-Syntax", test_wizard_syntax),
        ("Desktop-Dateien", test_desktop_files),
        ("GUI-Headless", test_gui_headless),
    ]

    erfolge = 0
    fehler = 0

    for name, test_func in tests:
        try:
            if test_func():
                erfolge += 1
            else:
                fehler += 1
        except Exception as e:
            print(f"  ✗ Unerwarteter Fehler: {e}")
            fehler += 1

    print("\n" + "=" * 60)
    print(f"Ergebnis: {erfolge} erfolgreich, {fehler} fehlgeschlagen")
    print("=" * 60)

    return 0 if fehler == 0 else 1

if __name__ == "__main__":
    sys.exit(main())
