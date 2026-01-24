#!/bin/bash
# shellcheck source=00_config.sh disable=SC2154  # Variablen aus Config-Modul

# ============================================================================
# MCI COACHING OS - Modul: Desktop-Umgebung (KDE Plasma 6)
# ============================================================================
# Dieses Modul installiert KDE Plasma 6 als Desktop-Umgebung.
# KDE bietet eine moderne, anpassbare Oberfläche für den Bildungsbereich.
#
# Copyright (C) 2025 Meik Cierpka
# Lizenz: GNU General Public License v3
#
# ============================================================================
# FÜR SCHÜLER: Was ist eine Desktop-Umgebung?
# ============================================================================
# Eine Desktop-Umgebung (DE) ist die grafische Oberfläche, mit der du
# deinen Computer bedienst. Sie enthält:
#
# - Fenster-Manager: Verschiebt und verwaltet Programmfenster
# - Panel/Taskleiste: Zeigt laufende Programme
# - Datei-Manager: Navigiert durch Ordner und Dateien
# - Einstellungen: Passt das System an
#
# Beliebte Desktop-Umgebungen für Linux:
# ┌─────────────────────────────────────────────────────────────┐
# │  Name      │  Stil          │  Ressourcen-Verbrauch        │
# ├────────────┼────────────────┼──────────────────────────────┤
# │  KDE       │  Modern, reich │  Mittel                      │
# │  GNOME     │  Minimalistisch│  Mittel                      │
# │  XFCE      │  Klassisch     │  Niedrig                     │
# │  LXQt      │  Einfach       │  Sehr niedrig                │
# └────────────┴────────────────┴──────────────────────────────┘
#
# MCI Coaching OS verwendet KDE Plasma 6:
# - Moderne Oberfläche ähnlich Windows
# - Hochgradig anpassbar
# - Wayland-Unterstützung für bessere Grafik
# - Viele integrierte Programme
# ============================================================================

# Dieses Modul benötigt folgende Variablen:
# - target: Mount-Punkt für das neue System

# ============================================================================
# KDE PLASMA INSTALLIEREN
# ============================================================================

install_kde_plasma() {
    notify "Installiere KDE Plasma 6 Desktop-Umgebung..."

    # task-kde-desktop installiert den vollständigen KDE-Desktop
    # plasma-workspace-wayland aktiviert Wayland (moderner als X11)
    # kde-l10n-de fügt deutsche Übersetzungen hinzu
    chroot ${target}/ apt install -y \
        task-kde-desktop \
        plasma-workspace-wayland \
        kde-l10n-de

    success "KDE Plasma 6 installiert"
}

# ============================================================================
# FLATPAK UND FLATHUB EINRICHTEN
# ============================================================================
# Flatpak ist ein universelles Paketformat für Linux-Apps.
# Flathub ist der größte App-Store für Flatpak-Anwendungen.
#
# Vorteile von Flatpak:
# - Apps laufen isoliert (Sandbox-Sicherheit)
# - Immer aktuelle Versionen
# - Funktioniert auf allen Linux-Distributionen
# ============================================================================

setup_flatpak() {
    if [ "${ENABLE_FLATHUB}" != "true" ]; then
        return 0
    fi

    notify "Aktiviere Flatpak und Flathub App-Store..."

    cat <<'EOF' > ${target}/tmp/run_flatpak.sh
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

# Flatpak installieren
apt install -y flatpak

# Flathub Repository hinzufügen
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# KDE Discover Integration (grafischer App-Store)
apt install -y plasma-discover-backend-flatpak

EOF

    chroot ${target}/ bash /tmp/run_flatpak.sh
    rm -f ${target}/tmp/run_flatpak.sh

    success "Flatpak und Flathub aktiviert"
}

# ============================================================================
# NVIDIA-TREIBER INSTALLIEREN
# ============================================================================
# Falls eine NVIDIA-Grafikkarte erkannt wurde, werden die proprietären
# Treiber installiert. Diese bieten bessere Leistung als Open-Source.
# ============================================================================

install_nvidia_driver() {
    if [ -z "${NVIDIA_PACKAGE}" ]; then
        return 0
    fi

    notify "Installiere NVIDIA-Treiber: ${NVIDIA_PACKAGE}..."

    # Dracut-Konfiguration für NVIDIA
    cat <<'EOF' > ${target}/etc/dracut.conf.d/10-nvidia.conf
# NVIDIA-Modprobe-Konfigurationen ins initramfs einbinden
install_items+=" /etc/modprobe.d/nvidia-blacklists-nouveau.conf /etc/modprobe.d/nvidia.conf /etc/modprobe.d/nvidia-options.conf "
EOF

    # NVIDIA-Treiber und 32-Bit-Bibliotheken installieren
    chroot ${target}/ apt install -y "${NVIDIA_PACKAGE}" nvidia-driver-libs:i386 linux-headers-amd64

    # Kernel-Parameter für NVIDIA anpassen
    kernel_params="${kernel_params} nvidia-drm.modeset=1"
    export kernel_params

    success "NVIDIA-Treiber installiert"

    # CUDA installieren falls gewünscht
    if [ "${ENABLE_CUDA}" == "true" ]; then
        install_cuda_toolkit
    fi
}

# ============================================================================
# CUDA TOOLKIT INSTALLIEREN
# ============================================================================
# CUDA ermöglicht GPU-beschleunigte Berechnungen für:
# - Künstliche Intelligenz / Machine Learning (PyTorch, TensorFlow)
# - Wissenschaftliche Berechnungen
# - Bild- und Videobearbeitung
#
# FÜR SCHÜLER: Was ist CUDA?
# ============================================================================
# CUDA ist eine Technologie von NVIDIA, die es ermöglicht, die Grafikkarte
# nicht nur für Spiele zu nutzen, sondern auch für Berechnungen.
#
# Eine GPU hat tausende kleine Rechenkerne, die parallel arbeiten.
# Das macht sie ideal für:
#   - KI-Training (z.B. ChatGPT wurde mit GPUs trainiert)
#   - Bildverarbeitung
#   - Simulationen
#
# Beispiel:
#   CPU: Berechnet eine Aufgabe nach der anderen (schnell, aber einzeln)
#   GPU: Berechnet tausende Aufgaben gleichzeitig (langsamer, aber parallel)
# ============================================================================

install_cuda_toolkit() {
    notify "Installiere NVIDIA CUDA Toolkit für KI-Anwendungen..."

    # Erklärung im Anfängermodus
    if declare -f show_student_box &>/dev/null; then
        show_student_box "Was ist CUDA?" \
"CUDA ermöglicht es, die Grafikkarte für Berechnungen zu nutzen:

  ┌─────────────────────────────────────────────────────────────┐
  │  Anwendungsbereich         │  Beispiele                     │
  ├────────────────────────────┼────────────────────────────────┤
  │  Künstliche Intelligenz    │  PyTorch, TensorFlow           │
  │  Maschinelles Lernen       │  Stable Diffusion, LLMs        │
  │  Wissenschaft              │  Simulationen, Analysen        │
  │  Kreativ-Software          │  Blender, DaVinci Resolve      │
  └────────────────────────────┴────────────────────────────────┘

Nach der Installation kannst du mit Python und PyTorch
eigene KI-Modelle trainieren!"
    fi

    # CUDA Toolkit und Entwicklungs-Tools installieren
    # nvidia-cuda-toolkit: CUDA Compiler (nvcc) und Runtime
    # nvidia-cuda-dev: Header-Dateien für Entwicklung
    # python3-pycuda: Python-Bindings für CUDA
    chroot ${target}/ apt install -y \
        nvidia-cuda-toolkit \
        nvidia-cuda-dev

    # Python ML-Bibliotheken mit CUDA-Unterstützung
    # Diese werden über pip installiert für aktuelle Versionen
    cat <<'EOF' > ${target}/tmp/install_ml_libs.sh
#!/bin/bash
set -e

# PyTorch mit CUDA-Unterstützung installieren (für alle Benutzer)
pip3 install --break-system-packages \
    torch \
    torchvision \
    torchaudio \
    numpy \
    pandas \
    matplotlib \
    jupyter

echo "PyTorch und Jupyter Notebook installiert"
EOF

    chroot ${target}/ bash /tmp/install_ml_libs.sh
    rm -f ${target}/tmp/install_ml_libs.sh

    # CUDA-Umgebungsvariablen setzen
    cat <<'EOF' > ${target}/etc/profile.d/cuda.sh
# CUDA Umgebungsvariablen
export PATH="/usr/local/cuda/bin:$PATH"
export LD_LIBRARY_PATH="/usr/local/cuda/lib64:$LD_LIBRARY_PATH"
EOF

    success "CUDA Toolkit und ML-Bibliotheken installiert"
    echo ""
    echo "  Installierte Pakete:"
    echo "  ─────────────────────────────────────────"
    echo "  • NVIDIA CUDA Toolkit (nvcc Compiler)"
    echo "  • PyTorch mit CUDA-Unterstützung"
    echo "  • Jupyter Notebook für interaktives Arbeiten"
    echo "  • NumPy, Pandas, Matplotlib für Datenanalyse"
    echo ""
    echo "  Erste Schritte:"
    echo "  ─────────────────────────────────────────"
    echo "  1. Terminal öffnen"
    echo "  2. 'jupyter notebook' starten"
    echo "  3. Neues Python-Notebook erstellen"
    echo "  4. import torch; print(torch.cuda.is_available())"
    echo ""
}

# ============================================================================
# INFORMATIONEN ANZEIGEN
# ============================================================================

show_desktop_info() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                   DESKTOP-ÜBERSICHT                            ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo "Desktop-Umgebung: KDE Plasma 6"
    echo "Display-Server:   Wayland"
    echo "Sprache:          Deutsch"
    echo ""
    if [ "${ENABLE_FLATHUB}" == "true" ]; then
        echo "Flatpak/Flathub:  Aktiviert"
        echo "                  Zusätzliche Apps via 'Discover' installieren"
    fi
    echo ""
    if [ -n "${NVIDIA_PACKAGE}" ]; then
        echo "Grafiktreiber:    ${NVIDIA_PACKAGE}"
        if [ "${ENABLE_CUDA}" == "true" ]; then
            echo "CUDA Toolkit:     Aktiviert (für KI/ML-Anwendungen)"
            echo "                  PyTorch, Jupyter Notebook installiert"
        fi
    fi
    echo ""
}

# ============================================================================
# HAUPTFUNKTION
# ============================================================================

install_desktop() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║            SCHRITT 9: DESKTOP INSTALLIEREN                     ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""

    install_kde_plasma
    setup_flatpak
    install_nvidia_driver
    show_desktop_info

    log "Desktop-Modul erfolgreich abgeschlossen"
}

# Wenn direkt ausgeführt (zum Testen)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "$0")/00_config.sh"
    install_desktop
fi
