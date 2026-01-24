<!--
============================================================================
MCI COACHING OS - Dialog: Installation abgeschlossen
============================================================================
Zeigt den Erfolgs-Dialog nach Abschluss der Installation.

FÜR SCHÜLER: Was ist eine Dialog-Komponente?
Eine Dialog-Komponente ist ein Popup-Fenster, das über dem Hauptinhalt
erscheint. Sie wird als eigene Vue-Datei erstellt, damit der Code
übersichtlich bleibt und wiederverwendbar ist.
============================================================================
-->
<template>
  <dialog ref="dialog">
    <h2>Installation erfolgreich!</h2>

    <p v-if="enableMok">
      MCI Coaching OS wurde erfolgreich installiert.
      <br><br>
      <strong>Entfernen Sie das Installationsmedium (USB-Stick) noch NICHT!</strong>
      <br><br>
      Nächste Schritte:
      <ol>
        <li>Computer neu starten</li>
        <li>MOK (Machine Owner Key) registrieren</li>
        <li>Computer ausschalten</li>
        <li>USB-Stick entfernen</li>
        <li>Computer wieder starten</li>
      </ol>
    </p>

    <p v-else>
      MCI Coaching OS wurde erfolgreich installiert.
      <br><br>
      Sie können jetzt:
      <ol>
        <li>Den Computer ausschalten</li>
        <li>Das Installationsmedium (USB-Stick) entfernen</li>
        <li>Den Computer wieder starten</li>
      </ol>
    </p>

    <button class="right-align mt-2" @click="close()">Schließen</button>
  </dialog>
</template>

<script>
export default {
  name: 'CompletedDialog',

  props: {
    // Wurde MOK aktiviert? Beeinflusst die angezeigte Anleitung
    enableMok: {
      type: Boolean,
      default: false
    }
  },

  methods: {
    // Öffnet den Dialog
    show() {
      this.$refs.dialog.showModal();
    },

    // Schließt den Dialog und sendet Event an Elternkomponente
    close() {
      this.$refs.dialog.close();
      this.$emit('closed');
    }
  }
}
</script>

<style scoped>
/* Dialog-Stil wird von base.css geerbt */
</style>
