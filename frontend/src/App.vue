<!--
============================================================================
MCI COACHING OS - Web-Installer
============================================================================
Eine deutsche Bildungs-Distribution für Schulen
Basierend auf dem Opinionated Debian Installer (ODIN)

Copyright (C) 2026 Meik Cierpka
Original ODIN Copyright (C) 2022-2026 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.
Siehe <https://www.gnu.org/licenses/> für Details.

============================================================================
FÜR SCHÜLER: Was macht diese Datei?
============================================================================
Dies ist eine Vue.js-Komponente - das Herzstück der Web-Oberfläche.
Vue.js ist ein JavaScript-Framework für interaktive Webseiten.

Die Datei besteht aus drei Teilen:
  1. <script>  - Die Logik (JavaScript-Code)
  2. <template> - Die Struktur (HTML)
  3. <style>   - Das Aussehen (CSS)

Wichtige Begriffe:
  - Komponente: Ein wiederverwendbarer Baustein der Oberfläche
  - v-model: Verbindet Eingabefelder mit JavaScript-Variablen
  - v-if/v-for: Bedingte Anzeige und Schleifen im HTML
  - fetch(): Sendet Anfragen an den Backend-Server
============================================================================
-->
<script>
import Password from "./components/Password.vue";
import CompletedDialog from "./components/CompletedDialog.vue";
import MokDialog from "./components/MokDialog.vue";
import DsgvoDialog from "./components/DsgvoDialog.vue";
import timezonesTxt from './assets/timezones.txt?raw';
import {nextTick, provide, ref} from "vue";

export default {
  components: {Password, CompletedDialog, MokDialog, DsgvoDialog},

  // ========================================================================
  // DATEN (data) - Alle Variablen die die Komponente verwendet
  // ========================================================================
  data() {
    return {
      // Fehlermeldungen für den Benutzer
      error_message: "",

      // Liste der verfügbaren Festplatten
      block_devices: [],

      // Status der Installation
      install_to_device_status: "",
      running: false,      // Läuft gerade eine Installation?
      finished: false,     // Ist die Installation fertig?
      overall_status: "",  // "green" bei Erfolg, "red" bei Fehler

      // Hardware-Erkennung
      has_nvidia: false,   // Hat der Computer eine NVIDIA-Grafikkarte?
      want_nvidia: false,  // Soll der NVIDIA-Treiber installiert werden?
      sb_state: "",        // SecureBoot-Status

      // WebSocket-Verbindung für Live-Ausgabe
      output_reader_connection: null,

      // Liste aller Zeitzonen
      timezones: [],

      // ====================================================================
      // INSTALLER-KONFIGURATION
      // Diese Werte werden an den Backend-Server gesendet
      // ====================================================================
      installer: {
        // Zielgerät
        DISK: undefined,

        // Benutzer-Einstellungen
        USERNAME: undefined,
        USER_FULL_NAME: undefined,
        USER_PASSWORD: undefined,
        ROOT_PASSWORD: undefined,

        // Verschlüsselung
        LUKS_PASSWORD: undefined,
        DISABLE_LUKS: undefined,
        ENABLE_TPM: undefined,

        // SecureBoot / MOK
        ENABLE_MOK_SIGNED_UKI: undefined,
        MOK_ENROLL_PASSWORD: undefined,

        // System-Konfiguration
        HOSTNAME: undefined,
        TIMEZONE: undefined,
        SWAP_SIZE: undefined,
        LOCALE: "de_DE.UTF-8",  // Deutsche Sprache als Standard

        // Software-Optionen
        NVIDIA_PACKAGE: " ",
        ENABLE_CUDA: false,     // CUDA für KI/ML-Anwendungen
        ENABLE_POPCON: false,   // DSGVO: Standardmäßig aus
        ENABLE_FLATHUB: true,

        // MCI-spezifische Einstellungen
        SCHOOL_NAME: "",
        ENABLE_LEARNING_UNITS: true,
        ACCEPT_DSGVO: false,
      }
    }
  },

  // ========================================================================
  // BERECHNETE EIGENSCHAFTEN (computed)
  // Diese Werte werden automatisch neu berechnet wenn sich Abhängigkeiten ändern
  // ========================================================================
  computed: {
    // ====================================================================
    // VALIDIERUNGSFUNKTIONEN (Client-seitig)
    // ====================================================================
    // FÜR SCHÜLER: Client-seitige Validierung gibt sofortiges Feedback,
    // BEVOR Daten an den Server gesendet werden. Das ist benutzerfreundlicher!
    // WICHTIG: Die Server-Validierung ist trotzdem wichtig für die Sicherheit.
    // ====================================================================

    // Prüft ob Benutzername gültig ist (Kleinbuchstaben, Zahlen, Unterstrich)
    isUsernameValid() {
      const username = this.installer.USERNAME;
      if (!username || username.length === 0 || username.length > 32) {
        return false;
      }
      // Muss mit Kleinbuchstabe oder Unterstrich beginnen
      const regex = /^[a-z_][a-z0-9_-]{0,31}$/;
      if (!regex.test(username)) {
        return false;
      }
      // Reservierte Namen
      const reserved = ['root', 'daemon', 'bin', 'sys', 'nobody', 'www-data'];
      return !reserved.includes(username);
    },

    // Prüft ob Hostname gültig ist (RFC 1123)
    isHostnameValid() {
      const hostname = this.installer.HOSTNAME;
      if (!hostname || hostname.length === 0 || hostname.length > 63) {
        return false;
      }
      const regex = /^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$/;
      return regex.test(hostname);
    },

    // Prüft ob LUKS-Passwort gültig ist (mindestens 12 Zeichen)
    isLuksPasswordValid() {
      if (this.installer.DISABLE_LUKS) {
        return true; // Wenn deaktiviert, keine Prüfung nötig
      }
      const password = this.installer.LUKS_PASSWORD;
      return password && password.length >= 12;
    },

    // Prüft ob Root-Passwort gültig ist (mindestens 8 Zeichen)
    isRootPasswordValid() {
      const password = this.installer.ROOT_PASSWORD;
      return password && password.length >= 8;
    },

    // Prüft ob User-Passwort gültig ist (mindestens 8 Zeichen)
    isUserPasswordValid() {
      const password = this.installer.USER_PASSWORD;
      return password && password.length >= 8;
    },

    // Prüft ob ein Zielgerät ausgewählt ist
    isDiskSelected() {
      return this.installer.DISK && this.installer.DISK.length > 0;
    },

    // Sammelt alle Validierungsfehler für Anzeige
    validationErrors() {
      const errors = [];
      if (!this.isDiskSelected) {
        errors.push("Bitte wählen Sie ein Zielgerät aus.");
      }
      if (!this.isUsernameValid && this.installer.USERNAME) {
        errors.push("Benutzername ungültig (nur Kleinbuchstaben, Zahlen, Unterstrich).");
      }
      if (!this.isHostnameValid && this.installer.HOSTNAME) {
        errors.push("Hostname ungültig (nur Buchstaben, Zahlen, Bindestriche).");
      }
      if (!this.isLuksPasswordValid) {
        errors.push("LUKS-Passwort muss mindestens 12 Zeichen haben.");
      }
      if (!this.isRootPasswordValid) {
        errors.push("Root-Passwort muss mindestens 8 Zeichen haben.");
      }
      if (!this.isUserPasswordValid) {
        errors.push("Benutzer-Passwort muss mindestens 8 Zeichen haben.");
      }
      return errors;
    },

    // Prüft ob die Installation gestartet werden kann
    can_start() {
      // Fehler vorhanden? → Nicht starten
      if(this.error_message.length > 0) {
        return false;
      }
      // DSGVO nicht akzeptiert? → Nicht starten
      if(!this.installer.ACCEPT_DSGVO) {
        return false;
      }
      // Alle Felder müssen valide sein
      if (!this.isDiskSelected) {
        return false;
      }
      if (this.installer.USERNAME && !this.isUsernameValid) {
        return false;
      }
      if (this.installer.HOSTNAME && !this.isHostnameValid) {
        return false;
      }
      if (!this.isLuksPasswordValid || !this.isRootPasswordValid || !this.isUserPasswordValid) {
        return false;
      }
      return true;
    },

    // Hostname des Servers (für API-Aufrufe)
    hostname() {
      return window.location.hostname;
    },

    // ====================================================================
    // SICHERHEIT: Protokoll-Erkennung für HTTPS/WSS
    // ====================================================================
    // FÜR SCHÜLER: Warum ist HTTPS wichtig?
    // HTTP überträgt Daten unverschlüsselt - wie eine Postkarte.
    // HTTPS verschlüsselt die Daten - wie ein versiegelter Brief.
    // Passwörter sollten NIEMALS über unverschlüsseltes HTTP gesendet werden!
    // ====================================================================

    // HTTP oder HTTPS basierend auf aktueller Seite
    httpProtocol() {
      return window.location.protocol === 'https:' ? 'https:' : 'http:';
    },

    // WS oder WSS basierend auf aktueller Seite
    wsProtocol() {
      return window.location.protocol === 'https:' ? 'wss:' : 'ws:';
    },

    // Backend-Port (kann über Umgebungsvariable angepasst werden)
    backendPort() {
      // In Produktion: gleicher Port wie Frontend
      // In Entwicklung: Port 5000
      return window.location.port === '8080' ? '5000' : (window.location.port || '5000');
    },

    // Basis-URL für Backend-Anfragen
    backendBaseUrl() {
      return `${this.httpProtocol}//${this.hostname}:${this.backendPort}`;
    }
  },

  // ========================================================================
  // SETUP - Wird einmal beim Erstellen der Komponente ausgeführt
  // ========================================================================
  setup() {
    // Diese Werte werden an Kind-Komponenten (Password.vue) weitergegeben
    provide('singlePasswordActive', ref(false));
    provide('singlePasswordValue', ref(""));
  },

  // ========================================================================
  // MOUNTED - Wird ausgeführt wenn die Komponente im Browser angezeigt wird
  // ========================================================================
  mounted() {
    this.get_available_timezones();
    this.check_login();
  },

  // ========================================================================
  // METHODEN (methods) - Funktionen die von der Komponente verwendet werden
  // ========================================================================
  methods: {
    // Prüft die Verbindung zum Backend und lädt die Konfiguration
    check_login() {
      this.fetch_from_backend("/login")
        .then(response => {
          // Prüfe ob EFI verfügbar ist (benötigt für Installation)
          if(!response.has_efi) {
            this.error_message = "Dieses System verwendet kein EFI. Der Installer funktioniert nur mit UEFI-Systemen."
          } else {
            this.error_message = "";
          }

          // Status übernehmen
          if(response.running) {
            this.running = true;
            this.finished = false;
          } else {
            this.running = false;
          }

          // Hardware-Erkennung
          this.has_nvidia = response.has_nvidia;
          this.want_nvidia = response.has_nvidia;
          this.sb_state = response.sb_state;

          // Vorkonfigurierte Werte vom Backend übernehmen
          for(const [key, value] of Object.entries(this.installer)) {
            if(key in response.environ) {
              if(key === "NVIDIA_PACKAGE" && response.environ[key] === "") {
                continue;
              } else if(key === "NVIDIA_PACKAGE" && response.environ[key].length > 0) {
                this.want_nvidia = true;
                this.has_nvidia = true;
              }
              console.debug(`Setze '${key}' vom Backend auf '${response.environ[key]}'`);
              this.installer[key] = response.environ[key];
            }
          }

          // Verfügbare Geräte und Ausgabe laden
          this.get_block_devices();
          this.read_process_output();
        })
        .catch((error) => {
          this.error_message = "Backend noch nicht verfügbar - bitte warten...";
          console.info("Backend noch nicht verfügbar");
          console.error(error);
          // Nach 1 Sekunde erneut versuchen
          setTimeout(this.check_login, 1000);
        });
    },

    // Lädt die Liste der verfügbaren Festplatten
    get_block_devices() {
      this.fetch_from_backend("/block_devices")
        .then(response => {
          console.debug(response);
          this.block_devices = response.blockdevices;

          // Prüfe für jedes Gerät ob es verwendbar ist
          for(const device of this.block_devices) {
            device.in_use = false;

            // Ist das Gerät bereits gemountet?
            if(device.mountpoint) {
              device.in_use = true;
            }

            // Haben Unterpartitionen Mountpoints?
            if("children" in device) {
              for (const child of device.children) {
                if (child.mountpoint) {
                  device.in_use = true;
                }
              }
            }

            // Leere Geräte (z.B. leere CD-Laufwerke) markieren
            if(device.size === "0B") {
              device.ro = true;
            }

            // Finale Verfügbarkeitsprüfung
            device.available = !(device.ro || device.in_use);
          }
        });
    },

    // Lädt die Liste der Zeitzonen
    get_available_timezones() {
      for(const line of timezonesTxt.split("\n")) {
        // Kommentarzeilen überspringen
        if(line.startsWith("#")) {
          continue;
        }
        this.timezones.push(line);
      }
    },

    // Verbindet sich mit dem WebSocket für Live-Ausgabe
    // SICHERHEIT: Verwendet WSS (verschlüsselt) wenn die Seite über HTTPS geladen wurde
    read_process_output() {
      this.output_reader_connection = new WebSocket(`${this.wsProtocol}//${this.hostname}:${this.backendPort}/process_output`);

      // Bei neuer Nachricht: Ausgabe aktualisieren
      this.output_reader_connection.onmessage = (event) => {
        this.install_to_device_status += event.data.toString();
        // Automatisch nach unten scrollen
        nextTick(() => {
          this.$refs.process_output_ta.scrollTop = 1000000;
        });
      }

      // Bei Verbindungsende: Status prüfen
      this.output_reader_connection.onclose = (event) => {
        console.log("WebSocket-Verbindung geschlossen");
        this.check_process_status();
      }
    },

    // Startet die Installation
    install() {
      this.running = true;

      // NVIDIA-Treiber-Einstellung verarbeiten
      if(this.installer["NVIDIA_PACKAGE"] !== " ") {
        // Paketname bereits vom Backend erhalten
      } else if(this.want_nvidia) {
        this.installer["NVIDIA_PACKAGE"] = "nvidia-driver";
      } else {
        this.installer["NVIDIA_PACKAGE"] = "";
      }

      // FormData erstellen und an Backend senden
      let data = new FormData();
      for(const [key, value] of Object.entries(this.installer)) {
        data.append(key, value);
      }

      fetch(`${this.backendBaseUrl}/install`, {"method": "POST", "body": data})
        .then(response => {
          if(!response.ok) {
            // Fehlertext vom Server lesen
            return response.text().then(text => {
              throw new Error(text || response.statusText);
            });
          }
          return response.json();
        })
        .then(result => {
          console.debug(result);
          this.finished = false;
          this.error_message = ""; // Fehler zurücksetzen bei Erfolg
        })
        .catch(error => {
          this.running = false;
          this.error_message = `Installationsfehler: ${error.message}`;
          console.error("Installation fehlgeschlagen:", error);
        });
    },

    // Prüft den Status des Installationsprozesses
    check_process_status() {
      this.fetch_from_backend("/process_status")
        .then(response => {
          console.debug(response);
          this.install_to_device_status = response.output;

          if(response.status == "FINISHED") {
            this.running = false;
            this.finished = true;

            if (response.return_code == 0) {
              this.overall_status = "green";
              this.$refs.completed_dialog.show();
            } else {
              this.overall_status = "red";
            }
          }
        });
    },

    // Stoppt die Installation und setzt zurück
    clear() {
      this.fetch_from_backend("/clear")
        .then(response => {
          console.log(response);
          this.install_to_device_status = "";
          this.overall_status = "";
          this.finished = false;
          this.running = false;
          this.error_message = ""; // Fehler zurücksetzen
        })
        .catch(error => {
          this.error_message = `Fehler beim Stoppen: ${error.message}`;
          console.error("Clear fehlgeschlagen:", error);
        });
    },

    // Hilfsfunktion für Backend-Anfragen
    // SICHERHEIT: Verwendet automatisch HTTPS wenn verfügbar
    fetch_from_backend(path) {
      let url = new URL(path, this.backendBaseUrl);
      return fetch(url.href)
        .then(response => {
          if(!response.ok) {
            return response.text().then(text => {
              throw new Error(text || response.statusText);
            });
          }
          return response.json();
        })
        .catch(error => {
          // Fehler weitergeben, aber mit besserem Kontext
          const errorMessage = error.message || 'Unbekannter Fehler';
          throw new Error(errorMessage);
        });
    },
  }
}
</script>

<!-- ======================================================================
     TEMPLATE - Die HTML-Struktur der Benutzeroberfläche
     ====================================================================== -->
<template>
  <!-- Banner/Logo -->
  <img alt="MCI Coaching OS Banner" class="logo" src="@/assets/Ceratopsian_installer.svg" />

  <!-- Kopfbereich mit Titel und Anleitung -->
  <header>
    <h1>MCI Coaching OS Installer</h1>
    <p>
      Die deutsche Bildungs-Distribution für Schulen, basierend auf
      <strong>Debian Testing</strong> (Rolling Release) mit <strong>KDE Plasma 6</strong>.
    </p>

    <h2>Anleitung</h2>
    <ul>
      <li>Der Installer <strong>überschreibt die gesamte Festplatte</strong>.</li>
      <li>Ich wiederhole: <strong>Ihre gesamte Festplatte wird überschrieben</strong>
          wenn Sie auf Installieren klicken. Diese Aktion kann nicht rückgängig gemacht werden.</li>
      <li>Bei Problemen drücken Sie den <em>Stoppen</em>-Button, öffnen Sie ein Terminal
          und untersuchen Sie das Problem.</li>
      <li>Das Passwort für Root im Live-System ist: <code>live</code></li>
    </ul>

    <h2>Funktionen</h2>
    <ul>
      <li>Debian Testing (Rolling Release) mit aktuellster Software</li>
      <li>KDE Plasma 6 Desktop-Umgebung</li>
      <li>Vollständige deutsche Lokalisierung</li>
      <li>Vollständige Festplattenverschlüsselung (DSGVO-konform)</li>
      <li>Schnelle Image-basierte Installation</li>
      <li>Vorinstallierte Lernmaterialien</li>
    </ul>
  </header>

  <!-- Hauptbereich mit Formular -->
  <main>
    <form>
      <!-- Fehlermeldung anzeigen (falls vorhanden) -->
      <!-- ACCESSIBILITY: role="alert" sorgt dafür, dass Screen Reader die Meldung vorlesen -->
      <div v-if="error_message" class="error-message" role="alert" aria-live="assertive">
        <strong>Fehler:</strong> {{error_message}}
      </div>

      <!-- ================================================================
           ZIELGERÄT AUSWÄHLEN
           ================================================================ -->
      <fieldset>
        <legend>Zielgerät für Installation</legend>

        <label for="DISK">Gerät auswählen</label>
        <select :disabled="block_devices.length==0 || running" id="DISK" v-model="installer.DISK">
          <option v-for="item in block_devices" :value="item.path" :disabled="!item.available">
            {{item.path}} {{item.model}} {{item.size}}
            {{item.ro ? '(Schreibgeschützt)' : ''}}
            {{item.in_use ? '(In Benutzung)' : ''}}
          </option>
        </select>

        <label for="DEBIAN_VERSION" class="mt-3">Debian-Version</label>
        <select id="DEBIAN_VERSION" disabled>
          <option value="testing" selected>Debian Testing (Rolling Release - aktuellstes KDE Plasma 6)</option>
        </select>
      </fieldset>

      <!-- ================================================================
           FESTPLATTENVERSCHLÜSSELUNG
           ================================================================ -->
      <fieldset>
        <legend>Festplattenverschlüsselung (LUKS)</legend>

        <input type="checkbox" v-model="installer.DISABLE_LUKS" id="DISABLE_LUKS" class="inline">
        <label for="DISABLE_LUKS" class="inline">Verschlüsselung deaktivieren (nicht empfohlen)</label>

        <Password v-model="installer.LUKS_PASSWORD" :disabled="running || installer.DISABLE_LUKS"
                  :is-main="true" label="Verschlüsselungspasswort"/>
        <span v-if="!installer.DISABLE_LUKS && installer.LUKS_PASSWORD && installer.LUKS_PASSWORD.length < 12" class="validation-hint">
          LUKS-Verschlüsselung benötigt mindestens 12 Zeichen
        </span>

        <input type="checkbox" v-model="installer.ENABLE_TPM" id="ENABLE_TPM" class="inline mt-3">
        <label for="ENABLE_TPM" class="inline mt-3">
          Mit TPM entsperren (automatisches Entsperren ohne Passwort-Eingabe)
        </label>
      </fieldset>

      <!-- ================================================================
           ADMINISTRATOR (ROOT)
           ================================================================ -->
      <fieldset>
        <legend>Administrator (Root)</legend>
        <p class="hint">Das Root-Passwort wird für Systemverwaltung benötigt.</p>
        <Password v-model="installer.ROOT_PASSWORD" :disabled="running" label="Root-Passwort"/>
      </fieldset>

      <!-- ================================================================
           NORMALER BENUTZER
           ================================================================ -->
      <fieldset>
        <legend>Normaler Benutzer</legend>

        <label for="USERNAME">Benutzername (nur Kleinbuchstaben)</label>
        <input type="text" id="USERNAME" v-model="installer.USERNAME"
               :disabled="running" placeholder="z.B. max"
               :class="{'invalid': installer.USERNAME && !isUsernameValid}"
               :aria-invalid="installer.USERNAME && !isUsernameValid"
               aria-describedby="username-hint">
        <span id="username-hint" v-if="installer.USERNAME && !isUsernameValid"
              class="validation-hint" role="alert">
          Nur Kleinbuchstaben, Zahlen und Unterstrich erlaubt
        </span>

        <label for="USER_FULL_NAME" class="mt-3">Vollständiger Name</label>
        <input type="text" id="USER_FULL_NAME" v-model="installer.USER_FULL_NAME"
               :disabled="running" placeholder="z.B. Max Mustermann">

        <Password v-model="installer.USER_PASSWORD" :disabled="running" label="Benutzer-Passwort"/>
      </fieldset>

      <!-- ================================================================
           SYSTEM-KONFIGURATION
           ================================================================ -->
      <fieldset>
        <legend>System-Konfiguration</legend>

        <label for="HOSTNAME">Computername (Hostname)</label>
        <input type="text" id="HOSTNAME" v-model="installer.HOSTNAME"
               :disabled="running" placeholder="z.B. mci-pc-01"
               :class="{'invalid': installer.HOSTNAME && !isHostnameValid}"
               :aria-invalid="installer.HOSTNAME && !isHostnameValid"
               aria-describedby="hostname-hint">
        <span id="hostname-hint" v-if="installer.HOSTNAME && !isHostnameValid"
              class="validation-hint" role="alert">
          Nur Buchstaben, Zahlen und Bindestriche erlaubt
        </span>

        <label for="TIMEZONE" class="mt-3">Zeitzone</label>
        <select :disabled="timezones.length==0 || running" id="TIMEZONE" v-model="installer.TIMEZONE">
          <option v-for="item in timezones" :value="item">{{ item }}</option>
        </select>

        <label for="SWAP_SIZE" class="mt-3">Auslagerungsspeicher (GB) - 0 zum Deaktivieren</label>
        <input type="number" id="SWAP_SIZE" v-model="installer.SWAP_SIZE" :disabled="running" min="0">

        <!-- NVIDIA-Treiber -->
        <input type="checkbox" v-model="want_nvidia" id="WANT_NVIDIA"
               class="inline mt-3" :disabled="!has_nvidia || running">
        <label for="WANT_NVIDIA" class="inline mt-3">
          Proprietären NVIDIA-Grafiktreiber installieren
        </label>

        <!-- CUDA Toolkit für KI/ML -->
        <br>
        <input type="checkbox" v-model="installer.ENABLE_CUDA" id="ENABLE_CUDA"
               class="inline mt-3 ml-4" :disabled="!want_nvidia || running">
        <label for="ENABLE_CUDA" class="inline mt-3">
          CUDA Toolkit installieren (PyTorch, Jupyter für KI/ML-Anwendungen)
        </label>

        <!-- Flatpak/Flathub -->
        <br>
        <input type="checkbox" v-model="installer.ENABLE_FLATHUB" id="ENABLE_FLATHUB"
               class="inline mt-3" :disabled="running">
        <label for="ENABLE_FLATHUB" class="inline mt-3">
          Flatpak und Flathub aktivieren (App-Store für zusätzliche Software)
        </label>

        <!-- Popcon (DSGVO-relevant) -->
        <br>
        <input type="checkbox" v-model="installer.ENABLE_POPCON" id="ENABLE_POPCON"
               class="inline mt-3" :disabled="running">
        <label for="ENABLE_POPCON" class="inline mt-3">
          An Debian-Paketumfrage teilnehmen (anonymisierte Statistik)
        </label>
      </fieldset>

      <!-- ================================================================
           BILDUNGSEINSTELLUNGEN (MCI-spezifisch)
           ================================================================ -->
      <fieldset>
        <legend>Bildungseinstellungen</legend>

        <label for="SCHOOL_NAME">Schulname (optional)</label>
        <input type="text" id="SCHOOL_NAME" v-model="installer.SCHOOL_NAME"
               :disabled="running" placeholder="z.B. Max-Mustermann-Gymnasium">

        <input type="checkbox" v-model="installer.ENABLE_LEARNING_UNITS" id="ENABLE_LEARNING_UNITS"
               class="inline mt-3" :disabled="running">
        <label for="ENABLE_LEARNING_UNITS" class="inline mt-3">
          Lerneinheiten installieren (Linux-Grundlagen, Python, Webentwicklung)
        </label>
      </fieldset>

      <!-- ================================================================
           SECUREBOOT / MOK
           ================================================================ -->
      <fieldset>
        <legend>SecureBoot</legend>

        <label for="sb_state">Aktueller Status</label>
        <input type="text" id="sb_state" disabled v-model="sb_state">

        <input type="checkbox" v-model="installer.ENABLE_MOK_SIGNED_UKI"
               class="inline mt-3" :disabled="running" />
        <label for="ENABLE_MOK_SIGNED_UKI" class="inline mt-3">
          MOK-signiertes UKI aktivieren (maximale Sicherheit)
        </label>

        <label class="mt-3">MOK-Registrierungspasswort</label>
        <Password v-model="installer.MOK_ENROLL_PASSWORD"
                  :disabled="running || !installer.ENABLE_MOK_SIGNED_UKI" />

        <button type="button" @click="this.$refs.mok_dialog.show()" class="mt-3">
          Was ist MOK? (Erklärung)
        </button>
      </fieldset>

      <!-- ================================================================
           DATENSCHUTZ (DSGVO)
           ================================================================ -->
      <fieldset>
        <legend>Datenschutz (DSGVO)</legend>

        <p class="hint">
          MCI Coaching OS speichert alle Daten lokal auf Ihrem Computer.
          Es werden keine personenbezogenen Daten an Server übertragen.
        </p>

        <input type="checkbox" v-model="installer.ACCEPT_DSGVO" id="ACCEPT_DSGVO"
               class="inline mt-3" required>
        <label for="ACCEPT_DSGVO" class="inline mt-3">
          Ich habe die Datenschutzhinweise gelesen und akzeptiere sie. *
        </label>

        <button type="button" @click="this.$refs.dsgvo_dialog.show()" class="mt-3">
          Datenschutzerklärung lesen
        </button>
      </fieldset>

      <!-- ================================================================
           INSTALLATION STARTEN
           ================================================================ -->
      <fieldset>
        <legend>Installation</legend>

        <button type="button" @click="install()" :disabled="!can_start || running" class="install-btn">
          Installieren auf {{ installer.DISK }} - FESTPLATTE WIRD ÜBERSCHRIEBEN
        </button>

        <br>
        <button type="button" @click="clear()" class="mt-2 stop-btn">Stoppen</button>

        <p v-if="!installer.ACCEPT_DSGVO" class="hint mt-3">
          Bitte akzeptieren Sie die Datenschutzerklärung um fortzufahren.
        </p>
      </fieldset>

      <!-- ================================================================
           PROZESS-AUSGABE
           ================================================================ -->
      <fieldset>
        <legend>Ausgabe</legend>
        <textarea ref="process_output_ta" :class="overall_status">{{ install_to_device_status }}</textarea>

        <a v-if="finished" :href="backendBaseUrl + '/download_log'"
           download class="mt-2">Protokoll herunterladen</a>
      </fieldset>
    </form>
  </main>

  <!-- Fußzeile -->
  <footer>
    <span>MCI Coaching OS Installer v0.9 BETA</span>
    <span>&copy; 2026 Meik Cierpka</span>
    <span>Basierend auf <a href="https://github.com/r0b0/debian-installer">ODIN</a></span>
  </footer>

  <!-- ======================================================================
       DIALOGE (ausgelagert in eigene Komponenten)
       ====================================================================== -->
  <CompletedDialog ref="completed_dialog" :enable-mok="installer.ENABLE_MOK_SIGNED_UKI" />
  <MokDialog ref="mok_dialog" />
  <DsgvoDialog ref="dsgvo_dialog" />
</template>

<!-- ========================================================================
     STYLE - Das Aussehen der Oberfläche (CSS)
     ======================================================================== -->
<style>
@import './assets/base.css';

/* ========================================================================
   GRUNDLAYOUT
   ======================================================================== */
#app {
  max-width: 1280px;
  margin: 0 auto;
  padding: 2rem;
  font-weight: normal;
}

header {
  line-height: 1.5;
}

.logo {
  display: block;
  width: 100%;
  padding-bottom: 12pt;
  grid-area: logo;
}

/* ========================================================================
   FARBEN UND LINKS
   ======================================================================== */
a, .green {
  text-decoration: none;
  color: #1a5fb4;  /* MCI Blau */
  transition: 0.4s;
}

.red {
  color: #cd130f;
}

/* Fehlermeldungen (mit besserer Sichtbarkeit für Accessibility) */
.error-message {
  background-color: #fde8e8;
  border: 1px solid #cd130f;
  border-radius: 4px;
  color: #cd130f;
  padding: 0.75em;
  margin-bottom: 1em;
}

/* ========================================================================
   FORMULAR-ELEMENTE
   ======================================================================== */
input:not(.inline), select, textarea {
  width: 100%;
}

textarea {
  height: 20em;
  font-family: monospace;
  font-size: 0.9em;
}

label:not(.inline) {
  display: block;
}

/* Hinweistexte */
.hint {
  color: #666;
  font-size: 0.9em;
  margin: 0.5em 0;
}

/* ========================================================================
   VALIDIERUNG
   ======================================================================== */
/* FÜR SCHÜLER: Diese Styles zeigen dem Benutzer,
   ob die Eingabe gültig oder ungültig ist. */

input.invalid, select.invalid {
  border-color: #cd130f;
  background-color: #fff5f5;
}

.validation-hint {
  color: #cd130f;
  font-size: 0.85em;
  display: block;
  margin-top: 0.3em;
}

.validation-errors {
  background-color: #fff5f5;
  border: 1px solid #cd130f;
  border-radius: 4px;
  padding: 1em;
  margin-bottom: 1em;
}

.validation-errors ul {
  margin: 0;
  padding-left: 1.5em;
}

.validation-errors li {
  color: #cd130f;
}

/* ========================================================================
   BUTTONS
   ======================================================================== */
.install-btn {
  background-color: #26a269;
  color: white;
  font-weight: bold;
  padding: 1em 2em;
  border: none;
  cursor: pointer;
}

.install-btn:hover:not(:disabled) {
  background-color: #1c7d4e;
}

.install-btn:disabled {
  background-color: #ccc;
  cursor: not-allowed;
}

.stop-btn {
  background-color: #c64600;
  color: white;
}

/* ========================================================================
   ABSTÄNDE
   ======================================================================== */
.mt-2 {
  margin-top: 0.5em;
}

.mt-3 {
  margin-top: 1em;
}

.right-align {
  float: right;
}

/* ========================================================================
   DIALOGE
   ======================================================================== */
dialog {
  max-width: 800px;
  max-height: 80vh;
  overflow-y: auto;
  padding: 2em;
  border-radius: 8px;
}

dialog h2 {
  margin-top: 0;
  color: #1a5fb4;
}

dialog h3 {
  color: #333;
  margin-top: 1.5em;
}

/* ========================================================================
   HOVER-EFFEKTE
   ======================================================================== */
@media (hover: hover) {
  a:hover {
    background-color: hsla(210, 100%, 37%, 0.2);
  }
}

/* ========================================================================
   DESKTOP-LAYOUT (ab 1024px Breite)
   ======================================================================== */
@media (min-width: 1024px) {
  body {
    display: flex;
    place-items: center;
  }

  #app {
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-template-areas:
        "logo logo"
        "header main"
        "footer footer";
    padding: 0 2rem;
  }

  .logo {
    margin: 0 2rem 0 0;
  }

  h1 {
    margin-top: 0;
  }

  footer {
    margin-top: 2em;
    grid-area: footer;
    justify-self: center;
  }
}

footer span {
  margin-right: 2em;
}
</style>
