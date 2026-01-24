#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: KI-Integration (Alpaca + Ollama)
# ============================================================================
# Dieses Modul installiert lokale KI-Werkzeuge für den Bildungsbereich.
# Alpaca ist eine benutzerfreundliche Oberfläche für Ollama.
#
# Copyright (C) 2026 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist Künstliche Intelligenz (KI)?
# ============================================================================
# KI (englisch: AI = Artificial Intelligence) beschreibt Computerprogramme,
# die "intelligent" erscheinen - sie können Texte schreiben, Fragen
# beantworten, Bilder erkennen und vieles mehr.
#
# ┌─────────────────────────────────────────────────────────────┐
# │                    KI-WERKZEUGE                             │
# ├─────────────────────────────────────────────────────────────┤
# │  Alpaca       │  Benutzeroberfläche für KI-Modelle         │
# │  Ollama       │  Lokale KI-Engine (läuft auf deinem PC)    │
# │  Modelle      │  z.B. Llama, Mistral, Gemma                │
# └─────────────────────────────────────────────────────────────┘
#
# Warum lokal?
# - Datenschutz: Deine Daten verlassen nie deinen Computer
# - Offline: Funktioniert ohne Internet
# - Kostenlos: Keine API-Gebühren
# - Lerneffekt: Du verstehst, wie KI funktioniert!
#
# ============================================================================
# EXTERNE ZUGRIFFE
# ============================================================================
# Ollama kann auch von anderen Programmen genutzt werden:
#
#   - n8n: Automatisierungs-Workflows mit KI
#   - Claude Code: KI-gestützte Programmierung
#   - Eigene Python-Skripte: API auf Port 11434
#
# API-Endpunkt: http://localhost:11434/api
# ============================================================================

# Flatpak-Hilfsfunktionen laden
SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=../../lib/flatpak.sh
source "${SCRIPT_DIR}/../../lib/flatpak.sh" 2>/dev/null || true

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System
# - ENABLE_AI_TOOLS: true/false
# - ENABLE_AI_AMD_SUPPORT: true/false (für AMD GPU)
# - ENABLE_AI_EXTERNAL_ACCESS: true/false (für n8n, etc.)

# ============================================================================
# FLATPAK-IDS
# ============================================================================

# Alpaca - KI-Oberfläche (GTK4/GNOME)
FLATPAK_ALPACA="com.jeffser.Alpaca"

# Ollama Plugin - Lokale KI-Engine
FLATPAK_ALPACA_OLLAMA="com.jeffser.Alpaca.Plugins.Ollama"

# AMD ROCm Plugin - GPU-Beschleunigung für AMD
FLATPAK_ALPACA_AMD="com.jeffser.Alpaca.Plugins.AMD"

# ============================================================================
# KI-TOOLS KONFIGURIEREN
# ============================================================================

setup_ai_flatpaks() {
    if [ "${ENABLE_AI_TOOLS}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere KI-Werkzeuge für ersten Boot..."

    # Liste der KI-Flatpaks
    local flatpak_ids=(
        "${FLATPAK_ALPACA}"               # Alpaca GUI
        "${FLATPAK_ALPACA_OLLAMA}"        # Ollama Engine
    )

    # AMD GPU-Unterstützung hinzufügen falls gewünscht
    if [ "${ENABLE_AI_AMD_SUPPORT}" == "true" ]; then
        flatpak_ids+=("${FLATPAK_ALPACA_AMD}")
        notify "AMD ROCm-Unterstützung wird aktiviert"
    fi

    # First-Boot-Skript erstellen
    create_ai_flatpak_script "${flatpak_ids[@]}"

    success "KI-Werkzeuge für ersten Boot konfiguriert"
}

# ============================================================================
# FIRST-BOOT INSTALLATION SKRIPT
# ============================================================================

create_ai_flatpak_script() {
    local flatpak_ids=("$@")

    # Systemd-Service für First-Boot
    cat <<'EOF' > "${target}/etc/systemd/system/mci-flatpak-ai.service"
[Unit]
Description=MCI Coaching OS - KI-Werkzeuge installieren (Alpaca + Ollama)
After=network-online.target
Wants=network-online.target
ConditionPathExists=!/var/lib/mci-flatpak-ai-done

[Service]
Type=oneshot
ExecStart=/usr/local/bin/mci-flatpak-ai.sh
ExecStartPost=/usr/bin/touch /var/lib/mci-flatpak-ai-done
RemainAfterExit=yes
TimeoutStartSec=900
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

    # Installations-Skript erstellen
    cat > "${target}/usr/local/bin/mci-flatpak-ai.sh" <<'SCRIPT'
#!/bin/bash
# MCI Coaching OS - KI-Werkzeuge automatisch installieren
# Wird beim ersten Boot ausgeführt

set -e

echo "========================================"
echo "MCI Coaching OS - KI-Werkzeuge Setup"
echo "========================================"
echo ""
echo "Installiere Alpaca (KI-Oberfläche) und Ollama (KI-Engine)"
echo ""

# Warten auf stabiles Netzwerk
for i in {1..60}; do
    if ping -c 1 flathub.org &>/dev/null; then
        echo "Netzwerk verfügbar!"
        break
    fi
    echo "Warte auf Netzwerk... ($i/60)"
    sleep 2
done

# Flathub hinzufügen falls nicht vorhanden
if ! flatpak remote-list | grep -q flathub; then
    echo "Füge Flathub Repository hinzu..."
    flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
fi

# Flatpak-Anwendungen installieren
SCRIPT

    # Flatpak-IDs zum Skript hinzufügen
    echo "FLATPAKS=(" >> "${target}/usr/local/bin/mci-flatpak-ai.sh"
    for id in "${flatpak_ids[@]}"; do
        echo "    \"$id\"" >> "${target}/usr/local/bin/mci-flatpak-ai.sh"
    done
    echo ")" >> "${target}/usr/local/bin/mci-flatpak-ai.sh"

    cat >> "${target}/usr/local/bin/mci-flatpak-ai.sh" <<'SCRIPT'

echo ""
echo "Installiere ${#FLATPAKS[@]} KI-Komponenten..."
echo ""

for app in "${FLATPAKS[@]}"; do
    echo "→ Installiere: $app"
    if flatpak install -y --noninteractive flathub "$app"; then
        echo "  ✓ Erfolgreich"
    else
        echo "  ✗ Fehlgeschlagen (wird übersprungen)"
    fi
done

echo ""
echo "========================================"
echo "KI-Werkzeuge Installation abgeschlossen!"
echo "========================================"
echo ""
echo "Starte Alpaca über das Anwendungsmenü"
echo "oder mit: flatpak run com.jeffser.Alpaca"
echo ""
SCRIPT

    chmod +x "${target}/usr/local/bin/mci-flatpak-ai.sh"

    # Service aktivieren
    chroot "${target}/" systemctl enable mci-flatpak-ai.service 2>/dev/null || true
}

# ============================================================================
# OLLAMA EXTERNE ZUGRIFFE KONFIGURIEREN
# ============================================================================
# Ermöglicht anderen Programmen (n8n, Claude Code, etc.) den Zugriff auf Ollama
#
# FÜR SCHÜLER: Was bedeutet "externe Zugriffe"?
# ============================================================================
# Normalerweise kann nur Alpaca mit Ollama sprechen. Mit dieser Option
# können auch andere Programme wie n8n (Automatisierung) oder eigene
# Python-Skripte die KI nutzen.
#
# Der API-Endpunkt ist dann: http://localhost:11434
# ============================================================================

setup_ollama_external_access() {
    if [ "${ENABLE_AI_TOOLS}" != "true" ]; then
        return 0
    fi

    if [ "${ENABLE_AI_EXTERNAL_ACCESS}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere Ollama für externe Zugriffe..."

    # Systemd User-Service für Ollama API-Proxy
    # Dieser Service startet nach dem Login und ermöglicht externen Zugriff
    mkdir -p "${target}/etc/skel/.config/systemd/user"

    cat <<'EOF' > "${target}/etc/skel/.config/systemd/user/ollama-api-proxy.service"
[Unit]
Description=Ollama API Proxy für externe Zugriffe
Documentation=https://ollama.com/
After=default.target

[Service]
Type=simple
Environment="OLLAMA_HOST=0.0.0.0:11434"
# Wartet auf Alpaca's Ollama-Instanz und leitet Anfragen weiter
ExecStart=/bin/bash -c 'while true; do socat TCP-LISTEN:11434,fork,reuseaddr TCP:localhost:11435 2>/dev/null || sleep 5; done'
Restart=always
RestartSec=10

[Install]
WantedBy=default.target
EOF

    # Hinweis-Skript für Benutzer erstellen
    cat > "${target}/usr/local/bin/mci-ollama-info" <<'SCRIPT'
#!/bin/bash
# MCI Coaching OS - Ollama Informationen

cat << 'INFO'
╔═══════════════════════════════════════════════════════════════════════════╗
║                    MCI COACHING OS - OLLAMA KI-ENGINE                     ║
╠═══════════════════════════════════════════════════════════════════════════╣
║                                                                            ║
║  ALPACA GUI:                                                               ║
║    Starte "Alpaca" aus dem Anwendungsmenü für eine grafische Oberfläche   ║
║                                                                            ║
║  API-ZUGRIFF (für Entwickler):                                             ║
║    Endpunkt:  http://localhost:11434                                       ║
║    Modelle:   http://localhost:11434/api/tags                              ║
║    Chat:      http://localhost:11434/api/chat                              ║
║                                                                            ║
║  BEISPIEL (curl):                                                          ║
║    curl http://localhost:11434/api/generate -d '{                          ║
║      "model": "llama3.2",                                                  ║
║      "prompt": "Erkläre Python in einem Satz"                              ║
║    }'                                                                      ║
║                                                                            ║
║  PYTHON-BEISPIEL:                                                          ║
║    import requests                                                         ║
║    r = requests.post('http://localhost:11434/api/generate',                ║
║        json={'model': 'llama3.2', 'prompt': 'Hallo!', 'stream': False})   ║
║    print(r.json()['response'])                                             ║
║                                                                            ║
║  N8N-INTEGRATION:                                                          ║
║    Base URL: http://localhost:11434                                        ║
║    (oder http://host.docker.internal:11434 bei Docker)                     ║
║                                                                            ║
║  EMPFOHLENE MODELLE FÜR EINSTEIGER:                                        ║
║    • llama3.2      - Gute Balance aus Qualität und Geschwindigkeit        ║
║    • gemma2:2b     - Klein und schnell, gut für schwächere Hardware       ║
║    • mistral       - Sehr gute Textqualität                                ║
║                                                                            ║
║  Modelle herunterladen: Öffne Alpaca → Modelle → Modell hinzufügen        ║
║                                                                            ║
╚═══════════════════════════════════════════════════════════════════════════╝
INFO
SCRIPT

    chmod +x "${target}/usr/local/bin/mci-ollama-info"

    # Desktop-Datei für Ollama-Info
    mkdir -p "${target}/usr/share/applications"
    cat <<'EOF' > "${target}/usr/share/applications/mci-ollama-info.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Ollama API Info
Name[de]=Ollama API Informationen
Comment=Zeigt Informationen zur Ollama-API für Entwickler
Comment[de]=Zeigt Informationen zur Ollama-API für Entwickler
Exec=konsole -e /usr/local/bin/mci-ollama-info
Icon=help-info
Terminal=false
Categories=Development;Education;
Keywords=ollama;ai;ki;api;
EOF

    # socat installieren für API-Proxy (falls nötig)
    cat <<'EOF' >> "${target}/tmp/install_socat.sh"
#!/bin/bash
apt install -y socat 2>/dev/null || true
EOF
    chroot "${target}/" bash /tmp/install_socat.sh 2>/dev/null || true
    rm -f "${target}/tmp/install_socat.sh"

    success "Ollama externe Zugriffe konfiguriert"
}

# ============================================================================
# AMD GPU KONFIGURATION
# ============================================================================

setup_amd_rocm_environment() {
    if [ "${ENABLE_AI_TOOLS}" != "true" ]; then
        return 0
    fi

    if [ "${ENABLE_AI_AMD_SUPPORT}" != "true" ]; then
        return 0
    fi

    notify "Konfiguriere AMD ROCm-Umgebung..."

    # ROCm Umgebungsvariablen für Flatpak
    mkdir -p "${target}/etc/skel/.config/environment.d"
    cat <<'EOF' > "${target}/etc/skel/.config/environment.d/60-flatpak-rocm.conf"
# MCI Coaching OS - AMD ROCm für Flatpak-KI
# Aktiviert AMD GPU-Beschleunigung für Ollama/Alpaca
FLATPAK_GL_DRIVERS=ROCm:default
EOF

    # Benutzer zur render-Gruppe hinzufügen (für GPU-Zugriff)
    # Dies wird in 08_users.sh behandelt, hier nur Info
    echo "render" >> "${target}/tmp/user_groups_ai" 2>/dev/null || true

    success "AMD ROCm-Umgebung konfiguriert"
}

# ============================================================================
# KI-LERNEINHEIT ERSTELLEN
# ============================================================================

create_ai_learning_unit() {
    if [ "${ENABLE_AI_TOOLS}" != "true" ]; then
        return 0
    fi

    if [ "${ENABLE_LEARNING_UNITS}" != "true" ]; then
        return 0
    fi

    notify "Erstelle KI-Lerneinheit..."

    local le_dir="${target}/usr/share/mci-coaching-os/lerneinheiten/07-kuenstliche-intelligenz"
    mkdir -p "${le_dir}/beispiele"

    # README für KI-Lerneinheit
    cat > "${le_dir}/README.md" <<'EOF'
# Lerneinheit 7: Künstliche Intelligenz

## Was ist KI?

Künstliche Intelligenz (KI) beschreibt Computerprogramme, die Aufgaben
erledigen können, für die normalerweise menschliche Intelligenz nötig ist:

- Texte verstehen und schreiben
- Bilder erkennen
- Sprache verstehen
- Probleme lösen

## Lokale KI mit Ollama

Auf diesem Computer läuft **Ollama** - eine KI-Engine, die Modelle
direkt auf deiner Hardware ausführt. Das bedeutet:

✅ **Datenschutz**: Deine Daten verlassen nie deinen Computer
✅ **Offline**: Funktioniert ohne Internet (nach dem Modell-Download)
✅ **Kostenlos**: Keine API-Gebühren oder Abonnements
✅ **Lerneffekt**: Du verstehst, wie KI wirklich funktioniert

## Erste Schritte

### 1. Alpaca starten

Öffne "Alpaca" aus dem Anwendungsmenü. Das ist die grafische
Oberfläche für Ollama.

### 2. Ein Modell herunterladen

- Klicke auf "Modelle" oder das Plus-Symbol
- Wähle ein Modell (Empfehlung: `llama3.2` oder `gemma2:2b`)
- Warte, bis der Download abgeschlossen ist

### 3. Chatten

- Schreibe eine Nachricht in das Eingabefeld
- Drücke Enter oder klicke auf Senden
- Die KI antwortet!

## Für Fortgeschrittene: API-Zugriff

Ollama bietet eine REST-API auf Port 11434. Du kannst diese
aus Python oder anderen Programmen nutzen.

### Python-Beispiel

```python
import requests

response = requests.post('http://localhost:11434/api/generate', json={
    'model': 'llama3.2',
    'prompt': 'Erkläre mir Python in einem Satz.',
    'stream': False
})

print(response.json()['response'])
```

### Verfügbare Endpunkte

| Endpunkt | Beschreibung |
|----------|--------------|
| `/api/tags` | Liste aller installierten Modelle |
| `/api/generate` | Text generieren |
| `/api/chat` | Chat-Konversation |
| `/api/pull` | Modell herunterladen |

## Empfohlene Modelle

| Modell | Größe | Beschreibung |
|--------|-------|--------------|
| `llama3.2` | 2 GB | Gute Balance, schnell |
| `gemma2:2b` | 1.5 GB | Klein, sehr schnell |
| `mistral` | 4 GB | Hervorragende Textqualität |
| `codellama` | 4 GB | Spezialisiert auf Code |
| `llava` | 4 GB | Kann Bilder verstehen |

## Übungen

### Übung 1: Erste Konversation
Stelle der KI eine Frage über ein Thema, das dich interessiert.

### Übung 2: Programmier-Hilfe
Frage die KI, wie man in Python eine Liste sortiert.

### Übung 3: API-Test
Führe das Python-Beispiel oben aus und ändere den Prompt.

### Übung 4: Eigenes Projekt
Erstelle ein Python-Skript, das:
1. Den Benutzer nach einer Frage fragt
2. Die Frage an Ollama sendet
3. Die Antwort ausgibt

## Weiterführende Themen

- Was sind Large Language Models (LLMs)?
- Wie funktioniert ein Transformer?
- Was ist Prompt Engineering?
- Ethik und Grenzen von KI

## Ressourcen

- [Ollama Dokumentation](https://ollama.com/)
- [Alpaca auf GitHub](https://github.com/Jeffser/Alpaca)
EOF

    # Python-Beispielskript
    cat > "${le_dir}/beispiele/01_ollama_chat.py" <<'EOF'
#!/usr/bin/env python3
"""
MCI Coaching OS - Ollama Chat Beispiel
======================================

Dieses Skript zeigt, wie man die Ollama-API aus Python nutzt.

Voraussetzungen:
- Alpaca muss laufen (startet Ollama automatisch)
- Ein Modell muss heruntergeladen sein (z.B. llama3.2)

Ausführen:
    python3 01_ollama_chat.py
"""

import requests
import sys

# Ollama API-Endpunkt
OLLAMA_URL = "http://localhost:11434/api/generate"

def frage_ollama(prompt: str, model: str = "llama3.2") -> str:
    """
    Sendet eine Anfrage an Ollama und gibt die Antwort zurück.

    Args:
        prompt: Die Frage oder der Text für die KI
        model: Das zu verwendende Modell (Standard: llama3.2)

    Returns:
        Die Antwort der KI als String
    """
    try:
        response = requests.post(OLLAMA_URL, json={
            "model": model,
            "prompt": prompt,
            "stream": False  # Wir wollen die komplette Antwort auf einmal
        }, timeout=120)

        response.raise_for_status()
        return response.json()["response"]

    except requests.exceptions.ConnectionError:
        return "Fehler: Ollama ist nicht erreichbar. Ist Alpaca gestartet?"
    except requests.exceptions.Timeout:
        return "Fehler: Die Anfrage hat zu lange gedauert."
    except Exception as e:
        return f"Fehler: {e}"

def main():
    """Hauptfunktion - Interaktiver Chat"""
    print("=" * 60)
    print("MCI Coaching OS - Ollama Chat")
    print("=" * 60)
    print()
    print("Tippe deine Fragen ein. 'quit' oder 'exit' zum Beenden.")
    print()

    while True:
        try:
            # Benutzereingabe
            user_input = input("Du: ").strip()

            # Beenden?
            if user_input.lower() in ["quit", "exit", "q"]:
                print("Auf Wiedersehen!")
                break

            # Leere Eingabe überspringen
            if not user_input:
                continue

            # Anfrage an Ollama
            print("KI: ", end="", flush=True)
            antwort = frage_ollama(user_input)
            print(antwort)
            print()

        except KeyboardInterrupt:
            print("\nAbgebrochen.")
            break

if __name__ == "__main__":
    main()
EOF

    chmod +x "${le_dir}/beispiele/01_ollama_chat.py"

    # Fortgeschrittenes Beispiel: Streaming
    cat > "${le_dir}/beispiele/02_ollama_streaming.py" <<'EOF'
#!/usr/bin/env python3
"""
MCI Coaching OS - Ollama Streaming Beispiel
===========================================

Dieses Skript zeigt Streaming - die Antwort wird Wort für Wort
angezeigt, wie bei ChatGPT.

Ausführen:
    python3 02_ollama_streaming.py
"""

import requests
import json
import sys

OLLAMA_URL = "http://localhost:11434/api/generate"

def frage_ollama_streaming(prompt: str, model: str = "llama3.2"):
    """
    Sendet eine Anfrage an Ollama mit Streaming.
    Die Antwort wird Wort für Wort ausgegeben.
    """
    try:
        # Mit stream=True für Streaming-Antwort
        response = requests.post(OLLAMA_URL, json={
            "model": model,
            "prompt": prompt,
            "stream": True  # Streaming aktivieren!
        }, stream=True, timeout=120)

        response.raise_for_status()

        # Jede Zeile enthält ein JSON-Objekt
        for line in response.iter_lines():
            if line:
                data = json.loads(line)
                # Ausgabe ohne Zeilenumbruch
                print(data.get("response", ""), end="", flush=True)

                # Wenn fertig, Zeilenumbruch
                if data.get("done", False):
                    print()

    except requests.exceptions.ConnectionError:
        print("Fehler: Ollama ist nicht erreichbar.")
    except Exception as e:
        print(f"Fehler: {e}")

def main():
    print("=" * 60)
    print("MCI Coaching OS - Ollama Streaming Demo")
    print("=" * 60)
    print()

    frage = input("Deine Frage: ")
    print()
    print("KI: ", end="")
    frage_ollama_streaming(frage)

if __name__ == "__main__":
    main()
EOF

    chmod +x "${le_dir}/beispiele/02_ollama_streaming.py"

    success "KI-Lerneinheit erstellt"
}

# ============================================================================
# DESKTOP-VERKNÜPFUNG
# ============================================================================

create_ai_desktop_shortcut() {
    if [ "${ENABLE_AI_TOOLS}" != "true" ]; then
        return 0
    fi

    notify "Erstelle Desktop-Verknüpfung für KI-Lerneinheit..."

    # Verknüpfung auf dem Desktop
    cat <<'EOF' > "${target}/etc/skel/Desktop/ki-lerneinheit.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=KI Lerneinheit
Name[de]=KI Lerneinheit
Comment=Lerne Künstliche Intelligenz mit Ollama
Comment[de]=Lerne Künstliche Intelligenz mit Ollama
Exec=dolphin /usr/share/mci-coaching-os/lerneinheiten/07-kuenstliche-intelligenz
Icon=applications-science
Terminal=false
Categories=Education;
EOF

    chmod +x "${target}/etc/skel/Desktop/ki-lerneinheit.desktop"

    success "Desktop-Verknüpfung erstellt"
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_ai_info() {
    if [ "${ENABLE_AI_TOOLS}" != "true" ]; then
        return 0
    fi

    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   KI-ÜBERSICHT                                 ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Flatpak-Anwendungen (beim ersten Boot installiert):"
    echo "  • Alpaca - Benutzerfreundliche KI-Oberfläche"
    echo "  • Ollama Plugin - Lokale KI-Engine"
    if [ "${ENABLE_AI_AMD_SUPPORT}" == "true" ]; then
        echo "  • AMD ROCm Plugin - GPU-Beschleunigung"
    fi
    echo ""
    echo "Empfohlene KI-Modelle:"
    echo "  • llama3.2      - Gute Balance (2 GB)"
    echo "  • gemma2:2b     - Klein und schnell (1.5 GB)"
    echo "  • mistral       - Hohe Textqualität (4 GB)"
    echo ""
    if [ "${ENABLE_AI_EXTERNAL_ACCESS}" == "true" ]; then
        echo "Externe Zugriffe:"
        echo "  • API-Endpunkt: http://localhost:11434"
        echo "  • Für n8n, Claude Code, eigene Skripte"
        echo ""
    fi
    echo "Hinweis: Modelle werden in Alpaca heruntergeladen."
    echo "         Erster Start dauert etwas länger."
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_ai() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 13: KI-WERKZEUGE INSTALLIEREN               ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    setup_ai_flatpaks              # Alpaca + Ollama als Flatpak
    setup_amd_rocm_environment     # AMD GPU-Unterstützung
    setup_ollama_external_access   # Externe Zugriffe (n8n, etc.)
    create_ai_learning_unit        # Lerneinheit erstellen
    create_ai_desktop_shortcut     # Desktop-Verknüpfung
    show_ai_info

    log "KI-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_ai
fi
