# Lerneinheit 6: Netzwerke

## Lernziele

Nach dieser Einheit kannst du:
- Die Grundlagen von Netzwerken verstehen
- IP-Adressen und Ports erklären
- **DNS verstehen**: Wie Domainnamen aufgelöst werden
- **DHCP verstehen**: Automatische IP-Vergabe
- Wichtige Netzwerk-Befehle verwenden
- **Netzwerk-Sicherheit**: Angriffe kennen und sich schützen

---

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

| Typ | Beschreibung | Reichweite | Beispiel |
|-----|--------------|------------|----------|
| **PAN** | Personal Area Network | Wenige Meter | Bluetooth-Kopfhörer |
| **LAN** | Local Area Network | Ein Gebäude | Schulnetzwerk |
| **WLAN** | Wireless LAN | Ein Gebäude | Heim-WiFi |
| **MAN** | Metropolitan Area Network | Eine Stadt | Stadtweites Netz |
| **WAN** | Wide Area Network | Weltweit | Internet |

---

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

**Aufbau:** 4 Zahlen (0-255), getrennt durch Punkte = 32 Bit

### Subnetzmasken

Die **Subnetzmaske** bestimmt, welcher Teil der IP-Adresse das Netzwerk und welcher der Host ist:

```
IP-Adresse:    192.168.  1.100
Subnetzmaske:  255.255.255.  0
               ─────────┬──── ┬──
                Netzwerk │   Host
```

| Notation | Bedeutung |
|----------|-----------|
| `/24` oder `255.255.255.0` | 254 Hosts möglich |
| `/16` oder `255.255.0.0` | 65.534 Hosts möglich |
| `/8` oder `255.0.0.0` | 16 Millionen Hosts |

### Private IP-Bereiche (RFC 1918)

Diese Adressen werden **nicht** im Internet geroutet:

| Bereich | Adressen | Verwendung |
|---------|----------|------------|
| `10.0.0.0/8` | 10.0.0.0 - 10.255.255.255 | Große Unternehmen |
| `172.16.0.0/12` | 172.16.0.0 - 172.31.255.255 | Mittlere Netze |
| `192.168.0.0/16` | 192.168.0.0 - 192.168.255.255 | Heimnetzwerke |

### Spezielle Adressen

| Adresse | Bedeutung |
|---------|-----------|
| `127.0.0.1` | **Localhost** (dein eigener PC) |
| `0.0.0.0` | Alle Schnittstellen / unspezifisch |
| `255.255.255.255` | Broadcast (an alle im Netzwerk) |
| `169.254.x.x` | Link-Local (wenn DHCP fehlschlägt) |

### IPv6 (die Zukunft)

```
2001:0db8:85a3:0000:0000:8a2e:0370:7334
```

**Warum IPv6?**
- IPv4 hat nur ~4,3 Milliarden Adressen (nicht genug!)
- IPv6 hat 340 Sextillionen Adressen (3,4 × 10³⁸)
- Jedes Gerät kann eine eigene öffentliche IP haben

**Kurzschreibweise:**
```
2001:0db8:85a3:0000:0000:8a2e:0370:7334
        ↓ Führende Nullen weglassen
2001:db8:85a3:0:0:8a2e:370:7334
        ↓ Nullgruppen mit :: ersetzen
2001:db8:85a3::8a2e:370:7334
```

---

## Ports

Ein **Port** ist wie eine Tür an einer Adresse. Jeder Dienst nutzt einen Port:

```
┌───────────────────────────────────┐
│      Server 192.168.1.10          │
├───────┬───────┬───────┬───────────┤
│ :22   │ :80   │ :443  │ :3306     │
│ SSH   │ HTTP  │ HTTPS │ MySQL     │
└───────┴───────┴───────┴───────────┘
```

### Wichtige Ports

| Port | Dienst | Beschreibung |
|------|--------|--------------|
| 20, 21 | FTP | Dateiübertragung |
| 22 | SSH | Sichere Shell-Verbindung |
| 23 | Telnet | Unsichere Shell (veraltet) |
| 25 | SMTP | E-Mail senden |
| 53 | DNS | Namensauflösung |
| 67, 68 | DHCP | IP-Vergabe |
| 80 | HTTP | Webseiten (unverschlüsselt) |
| 443 | HTTPS | Webseiten (verschlüsselt) |
| 3306 | MySQL | Datenbank |
| 5432 | PostgreSQL | Datenbank |

**Komplette Adresse:** `192.168.1.100:80` (IP:Port)

### Port-Bereiche

| Bereich | Name | Bedeutung |
|---------|------|-----------|
| 0 - 1023 | Well-Known Ports | Standarddienste (Root-Rechte nötig) |
| 1024 - 49151 | Registered Ports | Registrierte Anwendungen |
| 49152 - 65535 | Dynamic Ports | Temporäre Verbindungen |

---

## DNS: Domain Name System

DNS ist das **"Telefonbuch des Internets"** - es übersetzt Namen in IP-Adressen.

### Warum DNS?

```
Mit DNS:    www.google.de
Ohne DNS:   142.250.186.35
```

Ohne DNS müsstest du dir alle IP-Adressen merken!

### DNS-Hierarchie

```
                    ┌─────────────┐
                    │  Root (.)   │
                    └──────┬──────┘
         ┌─────────────────┼─────────────────┐
         ▼                 ▼                 ▼
    ┌─────────┐       ┌─────────┐       ┌─────────┐
    │   .de   │       │  .com   │       │  .org   │
    └────┬────┘       └────┬────┘       └────┬────┘
         │                 │                 │
    ┌────▼────┐       ┌────▼────┐       ┌────▼────┐
    │google.de│       │google   │       │ wikime- │
    └─────────┘       │   .com  │       │  dia    │
                      └─────────┘       │  .org   │
                                        └─────────┘
```

### DNS-Auflösung: Schritt für Schritt

Was passiert, wenn du `www.github.com` eingibst?

```
┌──────────┐                     ┌──────────────┐
│ Browser  │  1. "www.github.com"│ DNS-Resolver │
│          │ ──────────────────▶ │ (vom ISP)    │
└──────────┘                     └───────┬──────┘
                                         │
     ┌───────────────────────────────────┘
     │ 2. Frage Root-Server
     ▼
┌────────────┐
│ Root (.)   │ → "Frag .com Server"
└────────────┘
     │
     │ 3. Frage .com Server
     ▼
┌────────────┐
│   .com     │ → "Frag github.com Server"
└────────────┘
     │
     │ 4. Frage github.com Server
     ▼
┌────────────┐
│ github.com │ → "IP ist 140.82.121.4"
└────────────┘
     │
     │ 5. Antwort zurück
     ▼
┌──────────┐
│ Browser  │ → Verbindet zu 140.82.121.4
└──────────┘
```

### DNS-Record-Typen

| Typ | Name | Beispiel | Bedeutung |
|-----|------|----------|-----------|
| **A** | Address | `192.168.1.1` | IPv4-Adresse |
| **AAAA** | IPv6 Address | `2001:db8::1` | IPv6-Adresse |
| **CNAME** | Canonical Name | `www → example.com` | Alias/Weiterleitung |
| **MX** | Mail Exchange | `mail.example.com` | E-Mail-Server |
| **TXT** | Text | `v=spf1 ...` | Textinformationen |
| **NS** | Name Server | `ns1.example.com` | DNS-Server für Domain |
| **PTR** | Pointer | Reverse DNS | IP → Name |

### DNS-Caching (TTL)

DNS-Antworten werden **gecached** (zwischengespeichert):

```bash
# TTL = Time To Live (wie lange der Cache gültig ist)
dig github.com

# Ausgabe enthält:
# github.com.  60  IN  A  140.82.121.4
#              │
#              └── TTL: 60 Sekunden
```

### DNS-Befehle

```bash
# Einfache Abfrage
host github.com

# Detaillierte Abfrage
dig github.com

# Nur bestimmten Record-Typ
dig github.com MX         # Mail-Server
dig github.com AAAA       # IPv6

# Anderen DNS-Server verwenden
dig @8.8.8.8 github.com   # Google DNS
dig @1.1.1.1 github.com   # Cloudflare DNS

# DNS-Cache leeren (systemd-resolved)
sudo systemd-resolve --flush-caches
```

### Bekannte DNS-Server

| Anbieter | IPv4 | IPv6 | Besonderheit |
|----------|------|------|--------------|
| **Google** | 8.8.8.8, 8.8.4.4 | 2001:4860:4860::8888 | Schnell |
| **Cloudflare** | 1.1.1.1, 1.0.0.1 | 2606:4700:4700::1111 | Datenschutz |
| **Quad9** | 9.9.9.9 | 2620:fe::fe | Malware-Filter |
| **DNS.WATCH** | 84.200.69.80 | 2001:1608:10:25::1 | Keine Logs (DE) |

---

## DHCP: Automatische IP-Vergabe

**DHCP** (Dynamic Host Configuration Protocol) vergibt IP-Adressen automatisch.

### Warum DHCP?

**Ohne DHCP** müsstest du bei jedem Gerät manuell einstellen:
- IP-Adresse
- Subnetzmaske
- Gateway (Router)
- DNS-Server

**Mit DHCP** passiert das automatisch!

### Der DORA-Prozess

```
┌────────────┐                              ┌─────────────┐
│   Client   │                              │ DHCP-Server │
│  (neu im   │                              │  (Router)   │
│  Netzwerk) │                              │             │
└─────┬──────┘                              └──────┬──────┘
      │                                            │
      │  1. DISCOVER (Broadcast)                   │
      │  "Gibt es einen DHCP-Server?"              │
      │ ─────────────────────────────────────────▶ │
      │                                            │
      │  2. OFFER                                  │
      │  "Hier, nimm 192.168.1.100"                │
      │ ◀───────────────────────────────────────── │
      │                                            │
      │  3. REQUEST                                │
      │  "Okay, ich nehme 192.168.1.100"           │
      │ ─────────────────────────────────────────▶ │
      │                                            │
      │  4. ACKNOWLEDGE                            │
      │  "Bestätigt! Du hast die IP für 24h"       │
      │ ◀───────────────────────────────────────── │
      │                                            │
```

**DORA** = **D**iscover → **O**ffer → **R**equest → **A**cknowledge

### Was DHCP vergibt

| Information | Beispiel |
|-------------|----------|
| IP-Adresse | 192.168.1.100 |
| Subnetzmaske | 255.255.255.0 |
| Gateway | 192.168.1.1 |
| DNS-Server | 192.168.1.1 oder 8.8.8.8 |
| Lease-Zeit | 86400 Sekunden (24h) |

### DHCP-Lease

Die IP-Adresse wird **geliehen** (nicht dauerhaft vergeben):

```
Lease-Prozess:
├── 0%   - Lease beginnt
├── 50%  - Client versucht Verlängerung (Renew)
├── 87.5%- Client fragt anderen Server (Rebind)
└── 100% - Lease abgelaufen, IP wird freigegeben
```

### DHCP-Befehle in Linux

```bash
# Aktuelle DHCP-Lease anzeigen
cat /var/lib/dhcp/dhclient.leases

# Neue IP anfordern
sudo dhclient -r eth0    # Alte IP freigeben
sudo dhclient eth0       # Neue IP holen

# Mit NetworkManager
sudo nmcli connection down "Verbindungsname"
sudo nmcli connection up "Verbindungsname"
```

### Statische vs. Dynamische IP

| Eigenschaft | Statische IP | Dynamische IP (DHCP) |
|-------------|--------------|----------------------|
| Konfiguration | Manuell | Automatisch |
| Ändert sich | Nie | Bei jedem Neustart möglich |
| Verwendung | Server, Drucker | PCs, Laptops, Smartphones |
| Verwaltung | Aufwendig | Einfach |

### DHCP-Reservierung

Der Router kann eine **feste IP für ein Gerät** reservieren:

```
MAC-Adresse: AA:BB:CC:DD:EE:FF → Immer 192.168.1.50
```

So hat z.B. dein PC immer dieselbe IP, obwohl DHCP verwendet wird.

---

## Das TCP/IP-Modell

```
┌─────────────────────────────────────────────────────────────────┐
│  Schicht 4: Anwendungsschicht                                   │
│  HTTP, FTP, SSH, DNS, DHCP, SMTP                                │
├─────────────────────────────────────────────────────────────────┤
│  Schicht 3: Transportschicht                                    │
│  TCP (zuverlässig), UDP (schnell)                               │
├─────────────────────────────────────────────────────────────────┤
│  Schicht 2: Internetschicht                                     │
│  IP, ICMP (ping), ARP                                           │
├─────────────────────────────────────────────────────────────────┤
│  Schicht 1: Netzzugangsschicht                                  │
│  Ethernet, WLAN, MAC-Adressen                                   │
└─────────────────────────────────────────────────────────────────┘
```

### TCP vs UDP

| Eigenschaft | TCP | UDP |
|-------------|-----|-----|
| Verbindung | Verbindungsorientiert | Verbindungslos |
| Zuverlässigkeit | Garantierte Zustellung | Keine Garantie |
| Reihenfolge | Pakete in Reihenfolge | Beliebige Reihenfolge |
| Geschwindigkeit | Langsamer | Schneller |
| Overhead | Mehr Daten | Weniger Daten |
| **Anwendung** | Web, E-Mail, Downloads | Streaming, Gaming, VoIP |

### Der TCP-Handshake

```
Client                          Server
   │                               │
   │──── SYN ────────────────────▶│
   │                               │
   │◀─── SYN + ACK ───────────────│
   │                               │
   │──── ACK ────────────────────▶│
   │                               │
   │   Verbindung hergestellt!     │
```

**Drei-Wege-Handshake:** SYN → SYN-ACK → ACK

---

## HTTP: Das Web-Protokoll

### HTTP-Request und Response

```
GET /index.html HTTP/1.1
Host: www.example.com
User-Agent: Mozilla/5.0
Accept: text/html

                         ┌────────────┐
                         │   Server   │
                         └────────────┘
                              │
                              ▼
HTTP/1.1 200 OK
Content-Type: text/html
Content-Length: 1234

<html>...</html>
```

### HTTP-Methoden

| Methode | Funktion | Beispiel |
|---------|----------|----------|
| **GET** | Daten abrufen | Webseite laden |
| **POST** | Daten senden | Formular absenden |
| **PUT** | Daten aktualisieren | Profil ändern |
| **DELETE** | Daten löschen | Account löschen |
| **PATCH** | Teilweise ändern | Nur E-Mail ändern |
| **HEAD** | Nur Header abrufen | Datei-Größe prüfen |

### HTTP-Statuscodes

| Code | Kategorie | Beispiele |
|------|-----------|-----------|
| **1xx** | Information | 100 Continue |
| **2xx** | Erfolg | 200 OK, 201 Created |
| **3xx** | Umleitung | 301 Moved, 302 Found |
| **4xx** | Client-Fehler | 400 Bad Request, 404 Not Found, 403 Forbidden |
| **5xx** | Server-Fehler | 500 Internal Error, 503 Unavailable |

### HTTPS: Verschlüsseltes HTTP

```
HTTP:   http://example.com    → Unverschlüsselt (unsicher!)
HTTPS:  https://example.com   → Mit TLS verschlüsselt (sicher)
```

**TLS-Handshake vereinfacht:**
1. Client: "Hallo, ich unterstütze diese Verschlüsselungen..."
2. Server: "Okay, hier ist mein Zertifikat"
3. Client: Prüft Zertifikat, erstellt Sitzungsschlüssel
4. Beide: Verschlüsselte Kommunikation beginnt

---

## Wichtige Netzwerk-Befehle

### ip - Netzwerk-Konfiguration

```bash
# IP-Adressen anzeigen
ip addr
ip a              # Kurzform

# Nur IPv4
ip -4 addr

# Routing-Tabelle (Gateway finden)
ip route
ip r              # Kurzform

# Schnittstelle aktivieren/deaktivieren
sudo ip link set eth0 up
sudo ip link set eth0 down
```

### ping - Verbindung testen

```bash
# 4 Pakete senden
ping -c 4 google.de

# Ausgabe:
# PING google.de (142.250.186.35): 56 data bytes
# 64 bytes from 142.250.186.35: icmp_seq=0 time=12.5 ms
# ...
# 4 packets transmitted, 4 received, 0% packet loss
```

### traceroute - Weg durchs Netzwerk

```bash
# Alle Stationen bis zum Ziel anzeigen
traceroute google.de

# Alternative (meist installiert)
mtr google.de
```

### ss - Offene Verbindungen

```bash
# Alle offenen Ports
ss -tulpn

# Nur TCP
ss -tlpn

# Nur Listening (wartende Server)
ss -l
```

### curl - HTTP-Anfragen

```bash
# Webseite abrufen
curl https://example.com

# Nur Header
curl -I https://example.com

# POST-Request
curl -X POST -d "name=test" https://api.example.com

# JSON senden
curl -X POST -H "Content-Type: application/json" \
     -d '{"name":"test"}' https://api.example.com
```

### nmap - Port-Scan (für eigene Systeme!)

```bash
# Installieren
sudo apt install nmap

# Eigenen PC scannen
nmap localhost

# Netzwerk scannen (nur eigenes!)
nmap 192.168.1.0/24

# Detaillierter Scan
nmap -sV -A localhost
```

**Wichtig:** Port-Scans nur auf eigenen Systemen oder mit Erlaubnis!

---

## Netzwerk-Sicherheit

### Häufige Angriffe

#### 1. Man-in-the-Middle (MITM)

```
Ohne Angriff:
[Client] ────────────────────────▶ [Server]

Mit MITM:
[Client] ────▶ [Angreifer] ────▶ [Server]
                   │
                   └── Liest/ändert Daten
```

**Schutz:** HTTPS verwenden, Zertifikate prüfen

#### 2. DNS-Spoofing

Der Angreifer fälscht DNS-Antworten:
```
Du fragst:  "Was ist die IP von bank.de?"
Angreifer:  "123.45.67.89" (seine Fake-Seite)
```

**Schutz:** DNSSEC, DoH/DoT (verschlüsseltes DNS)

#### 3. ARP-Spoofing

Der Angreifer täuscht vor, der Router zu sein:
```
Angreifer sendet: "Ich bin 192.168.1.1!"
Dein PC glaubt es und sendet alle Daten zum Angreifer
```

**Schutz:** Statische ARP-Einträge, Netzwerküberwachung

#### 4. DDoS (Distributed Denial of Service)

```
┌─────────┐
│  Bot 1  │───┐
├─────────┤   │
│  Bot 2  │───┼──────▶ [Server] → Überlastet!
├─────────┤   │
│  Bot 3  │───┘
└─────────┘
```

**Schutz:** CDN, Rate-Limiting, DDoS-Schutz-Dienste

### Firewall

Eine **Firewall** kontrolliert, welche Verbindungen erlaubt sind:

```bash
# UFW-Status prüfen (Ubuntu/Debian)
sudo ufw status verbose

# Firewall aktivieren
sudo ufw enable

# Standard: Alles blockieren, nur Erlaubtes durchlassen
sudo ufw default deny incoming
sudo ufw default allow outgoing

# SSH erlauben
sudo ufw allow ssh
sudo ufw allow 22/tcp

# Webserver erlauben
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Bestimmte IP erlauben
sudo ufw allow from 192.168.1.100

# Regel entfernen
sudo ufw delete allow 80/tcp
```

### SSH: Sichere Verbindung

```bash
# Verbindung zu einem Server
ssh benutzer@192.168.1.10

# Mit anderem Port
ssh -p 2222 benutzer@server

# SSH-Schlüssel erstellen (sicherer als Passwort!)
ssh-keygen -t ed25519 -C "mein-pc"

# Schlüssel auf Server kopieren
ssh-copy-id benutzer@server

# Dann: Passwort-Login deaktivieren in /etc/ssh/sshd_config
# PasswordAuthentication no
```

### WLAN-Sicherheit

| Standard | Sicherheit | Empfehlung |
|----------|------------|------------|
| WEP | Unsicher | **Niemals verwenden!** |
| WPA | Veraltet | Nicht empfohlen |
| WPA2 | Sicher | Minimum-Standard |
| WPA3 | Sehr sicher | Beste Wahl |

**Tipps für sicheres WLAN:**
- WPA3 oder mindestens WPA2 verwenden
- Langes, zufälliges Passwort (20+ Zeichen)
- SSID nicht verstecken (bringt keine Sicherheit)
- Regelmäßig Router-Updates installieren

### VPN: Virtual Private Network

```
Ohne VPN:
[Du] ────────────────────▶ [Webseite]
       │
       └── ISP sieht alles

Mit VPN:
[Du] ──verschlüsselt──▶ [VPN-Server] ────▶ [Webseite]
       │                        │
       └── ISP sieht nur        └── Webseite sieht
           verschlüsselte           VPN-IP
           Daten
```

**VPN-Anwendungen:**
- Privatsphäre in öffentlichen WLANs
- Geo-Blocking umgehen
- Sicherer Zugriff auf Firmennetzwerk

---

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

# 5. Alle Verbindungen
ss -tulpn
```

## Übung 2: Verbindungen testen

```bash
# 1. Teste lokale Verbindung
ping -c 3 127.0.0.1

# 2. Teste Gateway (Router)
ping -c 3 $(ip route | grep default | awk '{print $3}')

# 3. Teste Internet (ohne DNS)
ping -c 3 8.8.8.8

# 4. Teste DNS-Auflösung
ping -c 3 google.de

# 5. Traceroute zu Google
traceroute -m 15 google.de
```

## Übung 3: DNS erkunden

```bash
# 1. Verschiedene Record-Typen abfragen
dig google.de A
dig google.de MX
dig google.de TXT

# 2. DNS-Auflösungsweg verfolgen
dig +trace google.de

# 3. Verschiedene DNS-Server vergleichen
dig @8.8.8.8 github.com
dig @1.1.1.1 github.com
dig @9.9.9.9 github.com
```

## Übung 4: DHCP-Informationen

```bash
# 1. NetworkManager-Verbindungsinfo
nmcli device show

# 2. DHCP-Lease-Informationen (wenn vorhanden)
cat /var/lib/NetworkManager/*.lease 2>/dev/null || echo "Keine Lease-Datei gefunden"

# 3. Neue IP anfordern (Vorsicht!)
# sudo nmcli connection down "Verbindungsname"
# sudo nmcli connection up "Verbindungsname"
```

## Übung 5: Einfacher Python-Server

Erstelle einen lokalen Webserver:

```bash
# In einem Ordner mit HTML-Dateien
mkdir -p ~/uebungen/meine-webseite
echo "<h1>Hallo Welt!</h1>" > ~/uebungen/meine-webseite/index.html

cd ~/uebungen/meine-webseite
python3 -m http.server 8000
```

Dann öffne im Browser: `http://localhost:8000`

## Übung 6: Firewall einrichten

```bash
# 1. Status prüfen
sudo ufw status

# 2. Aktivieren (falls inaktiv)
sudo ufw enable

# 3. Regeln anzeigen
sudo ufw status numbered

# 4. SSH und HTTP erlauben
sudo ufw allow ssh
sudo ufw allow 8000/tcp   # Für Python-Server

# 5. Status wieder prüfen
sudo ufw status verbose
```

---

## Projekt: Netzwerk-Analyse-Tool

Erstelle ein Python-Skript für Netzwerk-Diagnose:

```python
#!/usr/bin/env python3
"""
Netzwerk-Analyse-Tool
Führt verschiedene Netzwerk-Tests durch.
"""

import subprocess
import socket
import sys

def get_ip_info():
    """Zeigt eigene IP-Adresse."""
    hostname = socket.gethostname()
    local_ip = socket.gethostbyname(hostname)
    print(f"Hostname: {hostname}")
    print(f"Lokale IP: {local_ip}")

def ping_host(host, count=3):
    """Pingt einen Host an."""
    print(f"\n--- Ping an {host} ---")
    result = subprocess.run(
        ["ping", "-c", str(count), host],
        capture_output=True,
        text=True
    )
    if result.returncode == 0:
        print(f"✓ {host} erreichbar")
        # Durchschnittliche Zeit extrahieren
        for line in result.stdout.split('\n'):
            if 'avg' in line:
                print(line)
    else:
        print(f"✗ {host} nicht erreichbar")

def check_dns(domain):
    """Prüft DNS-Auflösung."""
    print(f"\n--- DNS-Auflösung: {domain} ---")
    try:
        ip = socket.gethostbyname(domain)
        print(f"✓ {domain} → {ip}")
    except socket.gaierror:
        print(f"✗ DNS-Auflösung fehlgeschlagen")

def check_port(host, port):
    """Prüft ob ein Port offen ist."""
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.settimeout(2)
    result = sock.connect_ex((host, port))
    sock.close()

    if result == 0:
        print(f"✓ Port {port} offen auf {host}")
    else:
        print(f"✗ Port {port} geschlossen auf {host}")

def main():
    print("=" * 50)
    print("   NETZWERK-ANALYSE-TOOL")
    print("=" * 50)

    # 1. Eigene Infos
    get_ip_info()

    # 2. Verbindungstests
    ping_host("127.0.0.1")  # Localhost
    ping_host("8.8.8.8")    # Google DNS
    ping_host("google.de")  # Mit DNS

    # 3. DNS-Tests
    check_dns("github.com")
    check_dns("example.com")

    # 4. Port-Tests
    print("\n--- Port-Checks ---")
    check_port("google.com", 80)
    check_port("google.com", 443)
    check_port("localhost", 22)

    print("\n" + "=" * 50)
    print("   Analyse abgeschlossen!")
    print("=" * 50)

if __name__ == "__main__":
    main()
```

Speichern als `netzwerk_analyse.py` und ausführen:
```bash
chmod +x netzwerk_analyse.py
./netzwerk_analyse.py
```

---

## Quiz

1. **Was macht DNS?**
   - [ ] Verschlüsselt Webseiten
   - [x] Übersetzt Domainnamen in IP-Adressen
   - [ ] Vergibt IP-Adressen automatisch

2. **Wofür steht DHCP?**
   - [ ] Domain Host Control Protocol
   - [x] Dynamic Host Configuration Protocol
   - [ ] Direct Hypertext Connection Protocol

3. **Was ist der DORA-Prozess?**
   - [x] Discover, Offer, Request, Acknowledge (DHCP)
   - [ ] Download, Open, Read, Archive
   - [ ] DNS, Offer, Router, Address

4. **Welcher Port wird für HTTPS verwendet?**
   - [ ] 22
   - [ ] 80
   - [x] 443

5. **Was ist ein Man-in-the-Middle-Angriff?**
   - [ ] Ein Angriff auf den Router
   - [x] Ein Angreifer zwischen Client und Server
   - [ ] Ein Virus im Browser

6. **Welcher DNS-Record-Typ enthält die IPv4-Adresse?**
   - [x] A
   - [ ] MX
   - [ ] CNAME

7. **Was macht der Befehl `ss -tulpn`?**
   - [ ] Startet einen SSH-Server
   - [x] Zeigt offene Ports und Verbindungen
   - [ ] Testet die DNS-Auflösung

8. **Welches WLAN-Sicherheitsprotokoll sollte man NICHT verwenden?**
   - [x] WEP
   - [ ] WPA2
   - [ ] WPA3

---

## Weiterführende Themen

- **Wireshark:** Netzwerk-Pakete analysieren
- **VPN einrichten:** WireGuard, OpenVPN
- **Docker Networking:** Container-Netzwerke
- **Kubernetes:** Cluster-Netzwerke, Services, Ingress
- **BGP:** Wie das Internet funktioniert
- **IPv6 im Detail:** Subnetting, SLAAC, DHCPv6

---

**Vorherige Einheit:** [05 - Datenbanken](../05-datenbanken/README.md)
**Nächste Einheit:** [07 - Abschlussprojekt](../07-abschlussprojekt/README.md)

---

## Weiter zum Abschlussprojekt!

Du hast alle Grundlagen-Lerneinheiten abgeschlossen! Im **Abschlussprojekt** wendest du all dein Wissen an, um ein vollständiges Schulbibliotheks-System zu bauen.
