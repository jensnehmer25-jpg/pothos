# PÓTHOS ohne Mac – Wege mit einem Windows-Laptop

iOS-Apps lassen sich nur mit Xcode kompilieren, und Xcode läuft nur auf macOS. Du brauchst aber **keinen eigenen Mac**: Ein Mac in der Cloud übernimmt das Kompilieren, und dein Windows-Laptop dient nur als Steuerzentrale.

| Weg | Kosten | Aufwand | Gültigkeit auf dem iPhone | Empfehlung |
|---|---|---|---|---|
| **A** GitHub Actions baut, Sideloadly installiert | 0 € | mittel | 7 Tage, dann vom PC erneuern | zum Starten |
| **B** Apple Developer Program + TestFlight | 99 €/Jahr | einmalig mittel, danach gering | 90 Tage pro Build, Updates per WLAN | für die Dauer |
| **C** Gebrauchter Mac mini | ca. 350–500 € einmalig | gering | 7 Tage (kostenlos) bzw. 1 Jahr (bezahlt) | wenn du selbst weiterentwickeln willst |

In allen drei Fällen ist Schritt 1 gleich.

---

## Schritt 1 (für alle Wege): Code bei GitHub ablegen und in der Cloud bauen lassen

GitHub stellt kostenlose Mac-Rechner („Runner“) bereit. Der mitgelieferte Workflow `.github/workflows/ci.yml` macht bei jedem Hochladen Folgendes:

1. Er kompiliert und testet den Kern (Linux und macOS).
2. Er kompiliert die iOS-App und führt App- und UI-Tests im iPhone-Simulator aus.
3. Er erstellt eine **unsignierte App-Datei** `Pothos-unsigned.ipa` zum Herunterladen.
4. Er fotografiert die Hauptbildschirme im Simulator (Artefakt `Pothos-screenshots`).

So geht's unter Windows:

1. Kostenloses Konto auf **github.com** anlegen.
2. **Neues Repository** anlegen, z. B. `pothos`, Sichtbarkeit **Private** empfohlen.
   - *Private:* Das kostenlose Konto enthält 2.000 Minuten pro Monat. Mac-Minuten zählen zehnfach, das ergibt etwa **200 Mac-Minuten, also rund 10–15 Builds pro Monat**.
   - *Public:* unbegrenzt kostenlos, dafür ist der Quellcode öffentlich. Er enthält keine Tagebuchdaten, aber die Vorbelegung deines Berufsprofils (Position, Branche).
3. Den Projektinhalt hochladen:
   - **Am einfachsten mit Claude:** Verbinde in Claude dein GitHub-Konto (*claude.ai › Einstellungen › Connectors › GitHub*) und gib mir den Namen des Repositorys. Ich lade alles hoch, lese die Build-Protokolle und **behebe Compilerfehler direkt**, bis die App grün baut.
   - **Selbst:** [GitHub Desktop für Windows](https://desktop.github.com) installieren, das entpackte Verzeichnis `Pothos` als vorhandenes Repository hinzufügen (die Git-Historie ist enthalten) und *Publish repository* wählen.
4. Auf GitHub im Repository den Reiter **Actions** öffnen. Ein grüner Haken bedeutet, dass die App kompiliert und die Tests bestanden hat.
5. Im erfolgreichen Lauf unten unter **Artifacts** die Datei `Pothos-unsigned-ipa` herunterladen (ZIP mit der `.ipa`).

> Unter **Artifacts** findest du außerdem `Pothos-screenshots` mit Bildschirmfotos der wichtigsten Ansichten (mit Beispieldaten).

---

## Weg A – Kostenlos: Sideloadly unter Windows (7-Tage-Signatur)

> **Abkürzung:** Die jeweils neueste `Pothos-unsigned.ipa` liegt immer unter
> https://github.com/jensnehmer25-jpg/pothos/releases/tag/latest-build. Die Screenshots
> findest du unter https://github.com/jensnehmer25-jpg/pothos/tree/screenshots.

Die unsignierte `.ipa` muss mit einer Apple-ID signiert werden, bevor das iPhone sie akzeptiert. Unter Windows übernehmen das Werkzeuge wie **Sideloadly** oder **AltStore (AltServer für Windows)**. Sie nutzen dieselbe kostenlose Entwickler-Signatur, die auch Xcode mit einem Personal Team verwendet. Das ist **keine Umgehung** von Apples Schutz, die 7-Tage-Grenze bleibt bestehen.

**Wichtig vorab:**
- Das sind **Drittanbieter-Programme, nicht von Apple**. Du gibst dort eine Apple-ID ein. Empfehlung: eine **separate, nur dafür angelegte Apple-ID** nutzen, nicht deine Haupt-ID mit iCloud-Daten und Zahlungsmitteln.
- Lade die Programme nur von der offiziellen Website des Herstellers.
- Grenzen des kostenlosen Accounts: Signatur 7 Tage gültig, höchstens 3 selbst signierte Apps pro iPhone. HealthKit und Widgets bleiben aus (sie sind in PÓTHOS ohnehin optional).

**Ablauf (Sideloadly):**
1. Auf dem Windows-Laptop **iTunes** und **iCloud** installieren. Sideloadly verlangt in der Regel die Versionen von Apples Website, nicht aus dem Microsoft Store; siehe Hinweise auf der Sideloadly-Seite.
2. **Sideloadly** installieren und starten.
3. iPhone per USB verbinden, entsperren, „Diesem Computer vertrauen“.
4. `Pothos-unsigned.ipa` in Sideloadly ziehen, Apple-ID eingeben, **Start**.
5. Auf dem iPhone:
   - *Einstellungen › Allgemein › VPN & Geräteverwaltung* › Entwickler-Profil › **Vertrauen**.
   - *Einstellungen › Datenschutz & Sicherheit › Entwicklermodus* › **an** (Neustart bestätigen).
6. PÓTHOS starten.

**Alle 7 Tage:** iPhone anschließen und in Sideloadly mit **derselben Apple-ID** und denselben Einstellungen erneut installieren. Die Daten bleiben dabei erhalten. Sideloadly kann das auch automatisch per WLAN erledigen, wenn der PC läuft. Exportiere zur Sicherheit vor jeder Erneuerung ein Backup (*Einstellungen › Daten*).

**Updates:** Neue Version aus GitHub Actions herunterladen und genauso installieren.

---

## Weg B – Dauerhaft: Apple Developer Program + TestFlight (empfohlen)

Mit der Mitgliedschaft (99 € pro Jahr) installierst du PÓTHOS über Apples **TestFlight-App**, ohne Kabel, ohne Drittanbieter-Programme und ohne wöchentliches Erneuern. Die App wird dabei **nicht** im App Store veröffentlicht: Als „interner Tester“ siehst nur du sie, und dafür ist keine Prüfung durch Apple nötig.

**Einmalige Einrichtung, alles im Browser oder auf dem iPhone:**
1. Mitgliedschaft abschließen: **Apple Developer**-App auf dem iPhone › *Account › Enroll* (Identitätsprüfung per Ausweis-Scan, Freischaltung meist innerhalb von 1–2 Tagen).
2. developer.apple.com › *Certificates, Identifiers & Profiles* › **Identifiers** › neue App-ID mit deiner Bundle-ID (z. B. `de.deinname.pothos`).
3. appstoreconnect.apple.com › *Apps* › **+ Neue App** › iOS, Name „PÓTHOS“ (der Name muss im Store eindeutig sein, ggf. „PÓTHOS Personal“), Bundle-ID aus Schritt 2.
4. App Store Connect › *Benutzer und Zugriff › Integrationen › App Store Connect API* › **Schlüssel erzeugen** mit Rolle **Admin**. Die `.p8`-Datei herunterladen (nur einmal möglich!) und Key-ID sowie Issuer-ID notieren.
5. Einen Cloud-Build-Dienst wählen, der signiert und zu TestFlight hochlädt:
   - **Codemagic** (codemagic.io): Weboberfläche, kostenloses Kontingent für persönliche Projekte, verwaltet Zertifikate automatisch per API-Schlüssel. Für Windows-Nutzer am einfachsten.
   - **GitHub Actions:** Die Schlüssel kommen als *Secrets* ins Repository, und ein Workflow signiert und lädt hoch. Das richte ich gern ein, sobald die App grün baut.
6. **TestFlight** aus dem App Store auf dem iPhone installieren. Sobald der erste Build verarbeitet ist (meist 10–30 Minuten), erscheint PÓTHOS dort zur Installation.

**Danach:** Jede neue Version wird in der Cloud gebaut und erscheint automatisch in TestFlight. Ein Build ist 90 Tage gültig. Deine Daten bleiben bei Updates erhalten. Mit der Mitgliedschaft lassen sich auch **HealthKit** und **Widgets** aktivieren (CAPABILITIES.md).

---

## Weg C – Eigener (gebrauchter) Mac

Ein gebrauchter **Mac mini mit M1-Chip** reicht für Xcode und ist die bequemste Lösung, wenn du die App selbst weiterentwickeln, debuggen und direkt per Kabel installieren willst. Danach gilt die normale Anleitung in [INSTALLATION.md](INSTALLATION.md).

*Cloud-Macs zur Miete* (Remote-Desktop von Windows aus) eignen sich zum Arbeiten in Xcode. Dein iPhone lässt sich dort aber nicht per Kabel anschließen, sodass du für die Installation trotzdem Weg A oder B brauchst. Für dich lohnen sie sich daher kaum.

---

## Was nicht funktioniert

- Xcode unter Windows, auch nicht in virtuellen Maschinen: macOS darf laut Apple-Lizenz nur auf Apple-Hardware laufen.
- Swift für Windows: Damit lassen sich keine iOS-Apps bauen.
- „Dauerhafte“ Installationen ohne Signatur oder Jailbreak-Lösungen: nicht empfohlen und bewusst nicht beschrieben.
