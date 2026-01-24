# MCI Coaching OS - Datenlöschung (DSGVO Art. 17)

Diese Anleitung erklärt, wie Sie Ihre persönlichen Daten auf einem MCI Coaching OS System löschen können.

---

## Übersicht

Gemäß DSGVO Artikel 17 ("Recht auf Löschung") haben Sie das Recht, die Löschung Ihrer personenbezogenen Daten zu verlangen. Da MCI Coaching OS alle Daten **lokal auf Ihrem Computer** speichert, können Sie diese selbst löschen.

### Gespeicherte Datentypen

| Datentyp | Speicherort | Löschung |
|----------|-------------|----------|
| Benutzerkonto | `/home/BENUTZERNAME/` | Account löschen |
| Passwörter (verschlüsselt) | `/etc/shadow` | Account löschen |
| Systemkonfiguration | `/etc/hostname`, `/etc/timezone` | Zurücksetzen |
| Schulname | `/etc/mci-coaching-os/config` | Datei bearbeiten |
| Lernfortschritt | `/home/BENUTZERNAME/.mci/` | Verzeichnis löschen |

---

## Methode 1: Einzelnen Benutzer löschen

Wenn Sie nur Ihren Benutzeraccount und alle zugehörigen Daten löschen möchten:

```bash
# 1. Als root anmelden (oder sudo verwenden)
sudo -i

# 2. Benutzer und Home-Verzeichnis löschen
userdel -r BENUTZERNAME

# 3. Überprüfen ob gelöscht
ls /home/BENUTZERNAME
# Sollte "Keine solche Datei oder Verzeichnis" anzeigen
```

**Was wird gelöscht:**
- Home-Verzeichnis (`/home/BENUTZERNAME/`)
- Mail-Verzeichnis (`/var/mail/BENUTZERNAME`)
- Benutzereinträge in `/etc/passwd` und `/etc/shadow`
- Gruppeneinträge in `/etc/group`

---

## Methode 2: Alle persönlichen Daten löschen (Zurücksetzen)

Wenn Sie das System auf einen "sauberen" Zustand zurücksetzen möchten:

```bash
# 1. Als root anmelden
sudo -i

# 2. Alle nicht-System-Benutzer auflisten
awk -F: '$3 >= 1000 && $3 < 65534 {print $1}' /etc/passwd

# 3. Jeden Benutzer löschen (außer Systembenutzer)
for user in $(awk -F: '$3 >= 1000 && $3 < 65534 {print $1}' /etc/passwd); do
    echo "Lösche Benutzer: $user"
    userdel -r "$user"
done

# 4. MCI-spezifische Konfiguration löschen
rm -rf /etc/mci-coaching-os/
rm -rf /var/log/mci-installer/

# 5. Temporäre Dateien löschen
rm -rf /tmp/*
rm -rf /var/tmp/*
```

---

## Methode 3: Vollständige Datenlöschung (Festplatte)

Bei LUKS-verschlüsselten Systemen (Standard bei MCI Coaching OS):

### Option A: Passwort "vergessen"

Die einfachste Methode bei verschlüsselten Systemen:

1. Notieren Sie sich **nicht** das LUKS-Passwort
2. Starten Sie den Computer neu
3. Ohne das Passwort sind die Daten **unwiderruflich verloren**

Die AES-256 Verschlüsselung macht die Daten ohne Passwort praktisch unlesbar.

### Option B: LUKS-Header löschen (schnell)

```bash
# WARNUNG: Dies macht ALLE Daten auf der Partition unwiderruflich unlesbar!
# Nur ausführen, wenn Sie sicher sind!

# 1. Von USB/Live-System booten

# 2. LUKS-Header überschreiben (macht Daten unlesbar)
sudo dd if=/dev/urandom of=/dev/sda2 bs=1M count=16

# Erklärung: Der LUKS-Header enthält die Schlüssel.
# Ohne Header kann die Verschlüsselung nicht mehr entschlüsselt werden.
```

### Option C: Festplatte vollständig überschreiben (sicher)

```bash
# WARNUNG: Dies löscht ALLE Daten auf der Festplatte!

# Von USB/Live-System booten, dann:

# Schnelles Überschreiben (1 Durchgang)
sudo dd if=/dev/zero of=/dev/sda bs=4M status=progress

# Sicheres Überschreiben (für sensible Daten)
sudo shred -vfz -n 3 /dev/sda

# Erklärung:
# -v = Fortschritt anzeigen
# -f = Schreibschutz ignorieren
# -z = Am Ende mit Nullen überschreiben
# -n 3 = 3 Durchgänge mit Zufallsdaten
```

---

## Methode 4: Btrfs-Snapshots löschen

Falls Timeshift oder Btrfs-Snapshots verwendet werden:

```bash
# 1. Alle Snapshots auflisten
sudo btrfs subvolume list /

# 2. Snapshots löschen
sudo btrfs subvolume delete /path/to/snapshot

# Oder mit Timeshift:
sudo timeshift --delete-all
```

---

## Datenexport vor Löschung (DSGVO Art. 20)

Falls Sie Ihre Daten vor der Löschung exportieren möchten:

```bash
# Home-Verzeichnis sichern
tar -czvf /tmp/meine_daten.tar.gz /home/BENUTZERNAME/

# Auf USB-Stick kopieren
cp /tmp/meine_daten.tar.gz /media/usb/

# Verschlüsselt exportieren (empfohlen)
tar -czvf - /home/BENUTZERNAME/ | gpg -c > /media/usb/meine_daten.tar.gz.gpg
```

---

## Checkliste: Vollständige Löschung

Nach der Datenlöschung überprüfen:

- [ ] Benutzerkonten gelöscht (`grep BENUTZERNAME /etc/passwd`)
- [ ] Home-Verzeichnisse entfernt (`ls /home/`)
- [ ] MCI-Konfiguration gelöscht (`ls /etc/mci-coaching-os/`)
- [ ] Logs gelöscht (`ls /var/log/mci-installer/`)
- [ ] Snapshots entfernt (`btrfs subvolume list /`)
- [ ] Browser-Daten gelöscht (Firefox: `~/.mozilla/`)
- [ ] Temporäre Dateien entfernt (`/tmp/`, `/var/tmp/`)

---

## Technischer Hintergrund

### Warum ist LUKS-Verschlüsselung so sicher?

MCI Coaching OS verwendet LUKS2 mit AES-256-XTS:
- 256-Bit Schlüssellänge = 2^256 mögliche Kombinationen
- Brute-Force würde länger dauern als das Alter des Universums
- Ohne Passwort/Schlüssel sind die Daten kryptographisch sicher

### Was passiert bei der Installation?

1. Partition wird mit Zufallsdaten gefüllt
2. LUKS-Container wird erstellt (AES-256)
3. Master-Key wird mit Ihrem Passwort verschlüsselt
4. Dateisystem wird im verschlüsselten Container erstellt

---

## Kontakt

Bei Fragen zur Datenlöschung:

- E-Mail: datenschutz@mci-coaching.de
- GitHub: https://github.com/mci-coaching-team/mci-coaching-os/issues

---

**Stand:** Januar 2026
**Version:** 1.0
