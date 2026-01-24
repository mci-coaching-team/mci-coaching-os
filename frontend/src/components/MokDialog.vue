<!--
============================================================================
MCI COACHING OS - Dialog: MOK-Erklärung
============================================================================
Erklärt was MOK (Machine Owner Key) ist und zeigt die Registrierungsschritte.

FÜR SCHÜLER: Was ist MOK?
MOK steht für "Machine Owner Key" - dein eigener Sicherheitsschlüssel.
Er wird verwendet, um sicherzustellen, dass nur vertrauenswürdige
Software auf deinem Computer gestartet werden kann (SecureBoot).
============================================================================
-->
<template>
  <dialog ref="dialog">
    <h2>Was ist MOK (Machine Owner Key)?</h2>

    <p>
      <strong>Einfacher Modus</strong> (MOK deaktiviert):<br>
      Der Bootloader und Kernel werden von Microsoft/Debian signiert.
      Die initrd-Datei ist nicht signiert.
    </p>

    <p>
      <strong>Sicherer Modus</strong> (MOK aktiviert):<br>
      Der Installer erstellt einen eigenen Schlüssel (MOK) und signiert damit
      ein "Unified Kernel Image" (UKI), das Kernel und initrd enthält.
      Alle Boot-Dateien sind damit authentifiziert.
    </p>

    <p>
      <strong>Nach der Installation:</strong><br>
      Beim nächsten Start werden Sie aufgefordert, den MOK zu registrieren.
      Verwenden Sie das Passwort, das Sie hier eingegeben haben.
    </p>

    <div class="mok-screenshots" v-if="showScreenshots">
      <img src="@/assets/Screenshot_mok_import_01.png" alt="MOK Schritt 1" width="280" />
      <img src="@/assets/Screenshot_mok_import_02.png" alt="MOK Schritt 2" width="280" />
      <img src="@/assets/Screenshot_mok_import_03.png" alt="MOK Schritt 3" width="280" />
      <img src="@/assets/Screenshot_mok_import_04.png" alt="MOK Schritt 4" width="280" />
      <img src="@/assets/Screenshot_mok_import_05.png" alt="MOK Schritt 5" width="280" />
      <img src="@/assets/Screenshot_mok_import_06.png" alt="MOK Schritt 6" width="280" />
    </div>

    <button class="right-align mt-2" @click="close()">Schließen</button>
  </dialog>
</template>

<script>
export default {
  name: 'MokDialog',

  props: {
    // Screenshots anzeigen (können fehlen bei minimaler Installation)
    showScreenshots: {
      type: Boolean,
      default: true
    }
  },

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
.mok-screenshots {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 15px;
  justify-content: center;
}

.mok-screenshots img {
  border: 1px solid #ccc;
  border-radius: 4px;
}
</style>
