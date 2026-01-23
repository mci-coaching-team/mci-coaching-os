# Lerneinheit 6: Netzwerke

## Lernziele

Nach dieser Einheit kannst du:
- Die Grundlagen von Netzwerken verstehen
- IP-Adressen und Ports erklären
- Wichtige Netzwerk-Befehle verwenden
- Einfache Netzwerk-Diagnosen durchführen

## Was ist ein Netzwerk?

Ein **Netzwerk** verbindet Computer, damit sie Daten austauschen können.

```
┌──────────┐     ┌──────────┐     ┌──────────┐
│   PC 1   │────▶│  Router  │◀────│   PC 2   │
└──────────┘     └────┬─────┘     └──────────┘
                      │
                      ▼
                ┌──────────┐
                │ Internet │
                └──────────┘
```

### Netzwerktypen

| Typ | Beschreibung | Beispiel |
|-----|--------------|----------|
| LAN | Local Area Network (lokal) | Schulnetzwerk |
| WLAN | Wireless LAN (kabellos) | Heim-WiFi |
| WAN | Wide Area Network | Internet |

## IP-Adressen

Jeder Computer im Netzwerk braucht eine **IP-Adresse** - wie eine Postadresse.

### IPv4

```
192.168.1.100
│   │   │  │
│   │   │  └── Host (0-255)
│   │   └───── Subnetz
│   └───────── Subnetz
└───────────── Netzwerk
```

### Spezielle Adressen

| Adresse | Bedeutung |
|---------|-----------|
| `127.0.0.1` | Localhost (dein eigener PC) |
| `192.168.x.x` | Privates Netzwerk |
| `10.x.x.x` | Privates Netzwerk |
| `0.0.0.0` | Alle Schnittstellen |

### IPv6 (die Zukunft)

```
2001:0db8:85a3:0000:0000:8a2e:0370:7334
```

Länger, aber ermöglicht viel mehr Adressen!

## Ports

Ein **Port** ist wie eine Tür an einer Adresse. Jeder Dienst nutzt einen Port:

| Port | Dienst |
|------|--------|
| 22 | SSH (sichere Verbindung) |
| 80 | HTTP (Webseiten) |
| 443 | HTTPS (sichere Webseiten) |
| 3306 | MySQL (Datenbank) |
| 5000 | Oft für Entwicklung |

Komplette Adresse: `192.168.1.100:80`

## DNS: Domain Name System

DNS übersetzt Namen in IP-Adressen:

```
www.google.de  →  142.250.186.35
```

Ohne DNS müsstest du dir alle IP-Adressen merken!

## Wichtige Netzwerk-Befehle

### ip addr - Eigene IP-Adresse

```bash
ip addr
# oder kurz:
ip a
```

Zeigt alle Netzwerkschnittstellen und ihre IP-Adressen.

### ping - Verbindung testen

```bash
# Teste ob ein Server erreichbar ist
ping -c 4 google.de

# Ausgabe:
# PING google.de (142.250.186.35): 56 data bytes
# 64 bytes from 142.250.186.35: icmp_seq=0 time=12.5 ms
# ...
# 4 packets transmitted, 4 received, 0% packet loss
```

### host / dig - DNS-Abfragen

```bash
# Einfache DNS-Abfrage
host google.de

# Detaillierte DNS-Abfrage
dig google.de
```

### traceroute - Weg durchs Netzwerk

```bash
# Zeigt alle Stationen bis zum Ziel
traceroute google.de
```

### ss - Offene Verbindungen

```bash
# Alle offenen Ports anzeigen
ss -tulpn
```

### curl - HTTP-Anfragen

```bash
# Webseite abrufen
curl https://example.com

# Nur Header anzeigen
curl -I https://example.com
```

## Das TCP/IP-Modell

```
┌─────────────────────┐
│   Anwendungsschicht │  HTTP, FTP, SSH, DNS
├─────────────────────┤
│   Transportschicht  │  TCP, UDP
├─────────────────────┤
│   Internetschicht   │  IP, ICMP
├─────────────────────┤
│   Netzzugangsschicht│  Ethernet, WLAN
└─────────────────────┘
```

### TCP vs UDP

| TCP | UDP |
|-----|-----|
| Zuverlässig | Schnell |
| Prüft Ankunft | Keine Garantie |
| Für: Webseiten, E-Mail | Für: Streaming, Gaming |

## HTTP: Das Web-Protokoll

```
GET /index.html HTTP/1.1
Host: www.example.com
User-Agent: Mozilla/5.0
                              ▼
                         ┌────────────┐
                         │   Server   │
                         └────────────┘
                              │
                              ▼
HTTP/1.1 200 OK
Content-Type: text/html
<html>...</html>
```

### HTTP-Methoden

| Methode | Funktion |
|---------|----------|
| GET | Daten abrufen |
| POST | Daten senden |
| PUT | Daten aktualisieren |
| DELETE | Daten löschen |

### HTTP-Statuscodes

| Code | Bedeutung |
|------|-----------|
| 200 | OK - Alles gut |
| 301 | Redirect - Umleitung |
| 404 | Not Found - Nicht gefunden |
| 500 | Server Error - Serverfehler |

## Übung 1: Netzwerk-Infos sammeln

```bash
# 1. Deine IP-Adresse
ip addr | grep "inet "

# 2. Standard-Gateway (Router)
ip route | grep default

# 3. DNS-Server
cat /etc/resolv.conf

# 4. Hostname
hostname
```

## Übung 2: Verbindungen testen

```bash
# 1. Teste lokale Verbindung
ping -c 3 127.0.0.1

# 2. Teste Gateway (Router)
ping -c 3 $(ip route | grep default | awk '{print $3}')

# 3. Teste Internet
ping -c 3 8.8.8.8  # Google DNS

# 4. Teste DNS-Auflösung
ping -c 3 google.de
```

## Übung 3: Einfacher Python-Server

Erstelle einen lokalen Webserver:

```bash
# In einem Ordner mit HTML-Dateien
cd ~/uebungen/meine-webseite
python3 -m http.server 8000
```

Dann öffne im Browser: `http://localhost:8000`

## Sicherheit im Netzwerk

### Firewall

Eine **Firewall** kontrolliert, welche Verbindungen erlaubt sind:

```bash
# UFW-Status prüfen
sudo ufw status

# Wenn nicht aktiviert:
sudo ufw enable

# Port öffnen
sudo ufw allow 80/tcp
```

### SSH: Sichere Verbindung

```bash
# Verbindung zu einem Server
ssh benutzer@server-ip

# Mit Schlüssel (sicherer)
ssh -i schluessel.pem benutzer@server-ip
```

## Quiz

1. Was ist eine IP-Adresse?
   - [ ] Eine E-Mail-Adresse
   - [x] Eine eindeutige Adresse im Netzwerk
   - [ ] Ein Passwort

2. Welcher Port wird für HTTPS verwendet?
   - [ ] 22
   - [ ] 80
   - [x] 443

3. Was macht der Befehl `ping`?
   - [x] Testet ob ein Server erreichbar ist
   - [ ] Sendet eine E-Mail
   - [ ] Lädt eine Datei herunter

## Weiterführende Themen

- Wireshark: Netzwerk-Analyse
- VPN: Virtuelle private Netzwerke
- Docker: Container-Netzwerke
- Kubernetes: Cluster-Netzwerke

---

**Vorherige Einheit:** [05 - Datenbanken](../05-datenbanken/README.md)

---

## Herzlichen Glückwunsch!

Du hast alle Lerneinheiten abgeschlossen! Du kennst jetzt:
- Linux-Grundlagen
- Terminal-Befehle
- Python-Programmierung
- Webentwicklung
- Datenbanken
- Netzwerke

Weiter so! Die Informatik bietet noch viel mehr zu entdecken.
