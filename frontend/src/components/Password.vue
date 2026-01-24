<!--
============================================================================
MCI COACHING OS - Passwort-Komponente
============================================================================
Diese Vue.js-Komponente zeigt zwei Passwort-Eingabefelder an und prüft,
ob beide Eingaben übereinstimmen.

Copyright (C) 2026 Meik Cierpka
Original ODIN Copyright (C) 2022-2025 Robert T.

Dieses Programm ist freie Software unter der GNU General Public License v3.

============================================================================
FÜR SCHÜLER: Was macht diese Komponente?
============================================================================
Diese Komponente ist ein wiederverwendbarer Baustein für Passwort-Eingaben.
Sie wird mehrfach auf der Hauptseite verwendet (für verschiedene Passwörter).

Funktionen:
  - Zeigt zwei Eingabefelder an (Passwort + Wiederholung)
  - Prüft ob beide Passwörter übereinstimmen
  - Zeigt Fehlermeldung wenn sie nicht übereinstimmen
  - Optional: "Gleiches Passwort für alles"-Checkbox

Wichtige Konzepte:
  - Props: Werte die von außen übergeben werden (modelValue, disabled, isMain)
  - Emits: Events die nach außen gesendet werden (update:modelValue)
  - v-model: Zwei-Wege-Datenbindung zwischen Eingabefeld und Variable
============================================================================
-->

<template>
  <!-- Erstes Passwort-Feld -->
  <label for="pwd_1">{{ label || 'Passwort' }}</label>
  <input type="password" id="pwd_1" v-model="pwd_1" @input="data_update"
         :class="input_class" :disabled="disabledInput"
         :placeholder="isMain ? 'Mindestens 12 Zeichen (Master-Passwort)' : 'Mindestens 8 Zeichen'">

  <!-- Zweites Passwort-Feld (Wiederholung) -->
  <label for="pwd_2">{{ label || 'Passwort' }} (wiederholen)</label>
  <input type="password" id="pwd_2" v-model="pwd_2" @input="data_update"
         :class="input_class" :disabled="disabledInput"
         :placeholder="'Passwort erneut eingeben'">

  <!-- Checkbox für "Master-Passwort" (nur beim Hauptpasswort) -->
  <div v-if="isMain" class="master-password-option mt-2">
    <input type="checkbox" id="USE_SAME" @change="use_same_update" class="inline">
    <label for="USE_SAME" class="inline">
      <strong>Master-Passwort:</strong> Gleiches Passwort für LUKS, Root und Benutzer
    </label>
    <p class="hint" v-if="singlePasswordActive">
      ✓ Das Master-Passwort wird automatisch für alle Passwortfelder übernommen.
    </p>
  </div>

  <!-- Fehlermeldung wenn Passwörter nicht übereinstimmen -->
  <div class="error" v-if="error_message.length>0">{{error_message}}</div>

  <!-- Passwort-Stärke-Anzeige -->
  <div v-if="pwd_1.length > 0 && !error_message" class="password-strength">
    <span :class="strengthClass">{{ strengthText }}</span>
  </div>
</template>

<script>
import {inject} from "vue";

export default {
  name: "Password",

  // Props sind Werte die von der übergeordneten Komponente übergeben werden
  props: ['modelValue', 'disabled', 'isMain', 'label'],

  // Emits sind Events die an die übergeordnete Komponente gesendet werden
  emits: ['update:modelValue'],

  // ========================================================================
  // DATEN - Lokale Variablen dieser Komponente
  // ========================================================================
  data() {
    return {
      pwd_1: "",           // Erstes Passwort-Feld
      pwd_2: "",           // Zweites Passwort-Feld (Wiederholung)
      error_message: "",   // Fehlermeldung (z.B. "Passwörter stimmen nicht überein")
      input_class: "",     // CSS-Klasse für Eingabefelder (z.B. "error")
    }
  },

  // ========================================================================
  // SETUP - Wird beim Erstellen der Komponente ausgeführt
  // ========================================================================
  setup() {
    // Diese Werte werden von der übergeordneten Komponente bereitgestellt
    // und ermöglichen die "Gleiches Passwort"-Funktion
    const singlePasswordActive = inject('singlePasswordActive');
    const singlePasswordValue = inject('singlePasswordValue');
    return {singlePasswordActive, singlePasswordValue}
  },

  // ========================================================================
  // METHODEN - Funktionen dieser Komponente
  // ========================================================================
  methods: {
    // Wird aufgerufen wenn sich ein Passwort-Feld ändert
    data_update() {
      if(this.pwd_1 === this.pwd_2) {
        // Passwörter stimmen überein → Kein Fehler
        this.error_message = "";
        this.input_class = "";
        // Wert an übergeordnete Komponente senden
        this.$emit('update:modelValue', this.pwd_1);

        // Bei aktivierter "Gleiches Passwort"-Option: Wert synchronisieren
        if(this.singlePasswordActive)
          this.singlePasswordValue = this.pwd_1;
      } else {
        // Passwörter stimmen nicht überein → Fehler anzeigen
        this.error_message = "Passwörter stimmen nicht überein";
        this.input_class = "error";
        // Ungültigen Wert senden (undefined)
        this.$emit('update:modelValue', undefined);
      }
    },

    // Wird aufgerufen wenn die "Gleiches Passwort"-Checkbox geändert wird
    use_same_update(evt) {
      this.singlePasswordActive = evt.target.checked;
    }
  },

  // ========================================================================
  // BERECHNETE EIGENSCHAFTEN - Werden automatisch aktualisiert
  // ========================================================================
  computed: {
    // Prüft ob die Eingabefelder deaktiviert sein sollen
    disabledInput() {
      if(this.disabled)
        return true;
      if(this.isMain)
        return false;
      // Nicht-Hauptfelder werden deaktiviert wenn "Gleiches Passwort" aktiv ist
      return !!this.singlePasswordActive;
    },

    // Berechnet die Passwort-Stärke basierend auf Länge und Komplexität
    // FÜR SCHÜLER: Ein sicheres Passwort sollte:
    // - Mindestens 8 Zeichen haben
    // - Groß- und Kleinbuchstaben enthalten
    // - Mindestens eine Zahl enthalten
    // - Optional: Sonderzeichen (!@#$%...)
    passwordStrength() {
      const pwd = this.pwd_1;
      let score = 0;

      // Länge bewerten
      if(pwd.length >= 8) score++;
      if(pwd.length >= 12) score++;
      if(pwd.length >= 16) score++;

      // Komplexität bewerten
      if(/[a-z]/.test(pwd)) score++;       // Kleinbuchstaben
      if(/[A-Z]/.test(pwd)) score++;       // Großbuchstaben
      if(/[0-9]/.test(pwd)) score++;       // Zahlen
      if(/[^a-zA-Z0-9]/.test(pwd)) score++; // Sonderzeichen

      return score;
    },

    strengthClass() {
      const score = this.passwordStrength;
      if(score < 3) return 'weak';
      if(score < 5) return 'medium';
      return 'strong';
    },

    // Text für die Passwort-Stärke mit Tipps
    strengthText() {
      const pwd = this.pwd_1;
      const score = this.passwordStrength;

      if(pwd.length < 8) {
        return 'Zu kurz (mind. 8 Zeichen)';
      }

      // Fehlende Kriterien sammeln
      const missing = [];
      if(!/[a-z]/.test(pwd)) missing.push('Kleinbuchstaben');
      if(!/[A-Z]/.test(pwd)) missing.push('Großbuchstaben');
      if(!/[0-9]/.test(pwd)) missing.push('Zahlen');

      if(score < 3) {
        if(missing.length > 0) {
          return `Schwach - Füge hinzu: ${missing.join(', ')}`;
        }
        return 'Schwach';
      }

      if(score < 5) {
        if(missing.length > 0) {
          return `Mittel - Tipp: ${missing[0]} hinzufügen`;
        }
        return 'Mittel';
      }

      return 'Stark';
    }
  },

  // ========================================================================
  // WATCHER - Reagieren auf Änderungen von Variablen
  // ========================================================================
  watch: {
    // Wenn sich der gemeinsame Passwortwert ändert
    singlePasswordValue(v) {
      if(this.isMain) return;  // Hauptfeld ignorieren
      if(!this.singlePasswordActive) return;  // Nur wenn aktiv

      // Wert in beide Felder übernehmen
      this.pwd_1 = v;
      this.pwd_2 = v;
      this.$emit('update:modelValue', this.pwd_1);
    },

    // Wenn die "Gleiches Passwort"-Option aktiviert/deaktiviert wird
    singlePasswordActive(v) {
      console.debug("Gleiches Passwort aktiviert:", v);

      if(this.isMain && this.pwd_1 === this.pwd_2) {
        // Hauptfeld: Aktuellen Wert als gemeinsamen Wert setzen
        this.singlePasswordValue = this.pwd_1;
        return;
      }

      if(!v) return;  // Wenn deaktiviert: nichts tun

      // Gemeinsamen Wert übernehmen
      this.pwd_1 = this.singlePasswordValue;
      this.pwd_2 = this.singlePasswordValue;
      this.$emit('update:modelValue', this.pwd_1);
    }
  }
}
</script>

<style scoped>
/* Fehlermeldung (roter Text) */
div.error {
  color: #cd130f;
  font-size: 0.9em;
  margin-top: 0.25em;
}

/* Fehlerhafte Eingabefelder (roter Rand) */
input.error {
  border-color: #cd130f;
}

/* Passwort-Stärke-Anzeige */
.password-strength {
  font-size: 0.85em;
  margin-top: 0.25em;
}

.password-strength .weak {
  color: #cd130f;
}

.password-strength .medium {
  color: #c64600;
}

.password-strength .strong {
  color: #26a269;
}

.mt-2 {
  margin-top: 0.5em;
}

/* Master-Passwort-Option */
.master-password-option {
  background-color: #f0f7ff;
  border: 1px solid #1a5fb4;
  border-radius: 4px;
  padding: 0.75em;
  margin-top: 1em;
}

.master-password-option .hint {
  margin: 0.5em 0 0 0;
  font-size: 0.85em;
  color: #26a269;
}
</style>
