<!--
============================================================================
MCI COACHING OS - Dialog: Datenschutzerklärung (DSGVO)
============================================================================
Zeigt die Datenschutzerklärung gemäß DSGVO an.

FÜR SCHÜLER: Was ist die DSGVO?
DSGVO = Datenschutz-Grundverordnung - ein EU-Gesetz, das regelt,
wie persönliche Daten (Name, Passwörter, etc.) geschützt werden müssen.
MCI Coaching OS speichert alle Daten nur lokal auf deinem Computer!
============================================================================
-->
<template>
  <dialog ref="dialog">
    <h2>Datenschutzerklärung - MCI Coaching OS</h2>

    <h3>1. Verantwortlicher</h3>
    <p>
      Meik Cierpka<br>
      (Kontaktdaten auf Anfrage)
    </p>

    <h3>2. Welche Daten werden erhoben?</h3>
    <ul>
      <li>Benutzername und Passwort (lokal auf Ihrem Computer gespeichert)</li>
      <li>Systemkonfiguration wie Hostname und Zeitzone (lokal gespeichert)</li>
      <li>Optional: Schulname (nur lokal gespeichert)</li>
    </ul>

    <h3>3. Keine Datenübermittlung</h3>
    <p>
      MCI Coaching OS überträgt <strong>keine</strong> personenbezogenen Daten
      an Server oder Dritte. Alle Daten bleiben auf Ihrem Gerät.
    </p>

    <h3>4. Optionale Dienste</h3>
    <p>
      <strong>Debian Popcon:</strong> Falls aktiviert, werden anonymisierte
      Paketnutzungsstatistiken an Debian übermittelt. Diese Option ist
      standardmäßig deaktiviert.<br><br>
      <strong>Flathub:</strong> Bei Nutzung werden Metadaten von flathub.org
      heruntergeladen.
    </p>

    <h3>5. Ihre Rechte (DSGVO)</h3>
    <p>
      Gemäß DSGVO haben Sie das Recht auf Auskunft, Berichtigung und Löschung
      Ihrer Daten. Da alle Daten lokal auf Ihrem Computer gespeichert werden,
      können Sie diese jederzeit selbst verwalten und löschen.
    </p>

    <h3>6. Automatische Updates</h3>
    <p>
      MCI Coaching OS ist für automatische Sicherheitsupdates konfiguriert.
      Dabei werden Paketinformationen von Debian-Servern abgerufen, aber
      keine personenbezogenen Daten übertragen.
    </p>

    <button class="right-align mt-2" @click="close()">Schließen</button>
  </dialog>
</template>

<script>
export default {
  name: 'DsgvoDialog',

  methods: {
    show() {
      this.$refs.dialog.showModal();
    },

    close() {
      this.$refs.dialog.close();
      this.$emit('closed');
    }
  }
}
</script>

<style scoped>
/* Dialog-Stil wird von base.css geerbt */
h3 {
  margin-top: 1em;
  margin-bottom: 0.5em;
  font-size: 1.1em;
}

ul {
  margin-left: 1.5em;
}
</style>
