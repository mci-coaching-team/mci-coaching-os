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
  <dialog ref="dialog" class="dsgvo-dialog">
    <h2>Datenschutzerklärung - MCI Coaching OS</h2>

    <div class="dsgvo-content">
      <h3>1. Verantwortlicher</h3>
      <p>
        <strong>Meik Cierpka</strong><br>
        MCI Coaching Team<br>
        E-Mail: datenschutz@mci-coaching.de<br>
        <small>(Vollständige Postadresse auf Anfrage)</small>
      </p>

      <h3>2. Datenschutzbeauftragter</h3>
      <p>
        Für Fragen zum Datenschutz wenden Sie sich bitte an:<br>
        E-Mail: datenschutz@mci-coaching.de
      </p>

      <h3>3. Welche Daten werden erhoben?</h3>
      <ul>
        <li><strong>Benutzername:</strong> Ihr gewählter Anmeldename (lokal gespeichert)</li>
        <li><strong>Passwörter:</strong> Werden verschlüsselt auf Ihrem Computer gespeichert</li>
        <li><strong>Systemkonfiguration:</strong> Hostname, Zeitzone, Sprache (lokal)</li>
        <li><strong>Optional:</strong> Schulname (nur lokal gespeichert)</li>
      </ul>

      <div class="info-box">
        <strong>Master-Passwort:</strong><br>
        Wenn Sie die Option "Master-Passwort" aktivieren, wird dasselbe Passwort
        für die Festplattenverschlüsselung (LUKS), den Root-Benutzer und Ihren
        Benutzeraccount verwendet. Das Passwort wird nur lokal gespeichert und
        niemals übertragen.
      </div>

      <h3>4. Keine Datenübermittlung</h3>
      <p>
        MCI Coaching OS überträgt <strong>keine</strong> personenbezogenen Daten
        an Server oder Dritte. Alle Daten bleiben ausschließlich auf Ihrem Gerät.
      </p>

      <h3>5. Lokale System-Logs</h3>
      <p>
        Während der Installation werden technische Protokolle erstellt:
      </p>
      <ul>
        <li><strong>Installations-Log:</strong> Technische Schritte der Installation</li>
        <li><strong>System-Logs:</strong> Standard-Linux-Protokolle unter /var/log/</li>
      </ul>
      <p>
        <strong>Wichtig:</strong> Passwörter werden in Logs automatisch maskiert
        und niemals im Klartext gespeichert.
      </p>

      <h3>6. Optionale Dienste</h3>
      <p>
        <strong>Debian Popcon:</strong> Falls aktiviert, werden anonymisierte
        Paketnutzungsstatistiken an Debian übermittelt. Diese Option ist
        standardmäßig <em>deaktiviert</em>.<br><br>
        <strong>Flathub:</strong> Bei Nutzung werden Metadaten von flathub.org
        heruntergeladen. Flathub ist standardmäßig aktiviert, kann aber
        deaktiviert werden.
      </p>

      <h3>7. Ihre Rechte (DSGVO Art. 15-22)</h3>
      <p>Gemäß DSGVO haben Sie folgende Rechte:</p>
      <ul>
        <li><strong>Auskunft (Art. 15):</strong> Welche Daten sind gespeichert?</li>
        <li><strong>Berichtigung (Art. 16):</strong> Falsche Daten korrigieren</li>
        <li><strong>Löschung (Art. 17):</strong> Ihre Daten löschen lassen</li>
        <li><strong>Datenübertragbarkeit (Art. 20):</strong> Daten exportieren</li>
      </ul>
      <p>
        Da alle Daten lokal auf Ihrem Computer gespeichert werden, können Sie
        diese jederzeit selbst verwalten und löschen. Eine Anleitung finden Sie
        in der Dokumentation unter <code>/usr/share/doc/mci-coaching-os/</code>.
      </p>

      <h3>8. Datenlöschung</h3>
      <p>
        Zur vollständigen Löschung Ihrer Daten können Sie:
      </p>
      <ul>
        <li>Ihren Benutzer-Account löschen (<code>sudo userdel -r BENUTZERNAME</code>)</li>
        <li>Die Festplatte sicher löschen (bei Verschlüsselung: Passwort vergessen genügt)</li>
        <li>Das System neu installieren</li>
      </ul>

      <h3>9. Automatische Updates</h3>
      <p>
        MCI Coaching OS ist für automatische Sicherheitsupdates konfiguriert.
        Dabei werden Paketinformationen von Debian-Servern abgerufen, aber
        <strong>keine personenbezogenen Daten übertragen</strong>.
      </p>

      <h3>10. Verschlüsselung</h3>
      <p>
        Bei aktivierter Festplattenverschlüsselung (LUKS) werden alle Ihre Daten
        mit AES-256 verschlüsselt. Ohne Ihr Passwort kann niemand auf die Daten
        zugreifen - auch nicht der Hersteller oder Schuladministratoren.
      </p>

      <div class="info-box">
        <strong>Weitere Informationen:</strong><br>
        <a href="https://github.com/mci-coaching-team/mci-coaching-os" target="_blank">
          GitHub: mci-coaching-team/mci-coaching-os
        </a>
      </div>
    </div>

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
.dsgvo-dialog {
  max-width: 700px;
  max-height: 80vh;
}

.dsgvo-content {
  max-height: 60vh;
  overflow-y: auto;
  padding-right: 1em;
}

h3 {
  margin-top: 1.2em;
  margin-bottom: 0.5em;
  font-size: 1.1em;
  color: #1a5fb4;
}

ul {
  margin-left: 1.5em;
  margin-bottom: 0.5em;
}

li {
  margin-bottom: 0.3em;
}

.info-box {
  background-color: #f0f7ff;
  border: 1px solid #1a5fb4;
  border-radius: 4px;
  padding: 0.75em;
  margin: 1em 0;
}

.info-box a {
  color: #1a5fb4;
}

code {
  background-color: #f5f5f5;
  padding: 0.1em 0.3em;
  border-radius: 3px;
  font-size: 0.9em;
}
</style>
