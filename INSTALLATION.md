# Installation – PÓTHOS auf dem eigenen iPhone

Diese Anleitung beschreibt die private Installation **ohne App Store**, direkt über Xcode.

> **Kein Mac?** Dann gilt [WINDOWS.md](WINDOWS.md): Ein Cloud-Mac baut die App, installiert wird von Windows aus oder über TestFlight.

> **Wichtig:** Die App wurde in einer Linux-Umgebung ohne Xcode entwickelt. Der plattformunabhängige Kern (PothosKit) ist dort kompiliert und getestet. Der erste Build der iOS-App findet auf deinem Mac statt. Falls Xcode dabei Fehler meldet, siehe Abschnitt „Erster Build: Fehler beheben“.

---

## 1. Xcode auf dem Mac installieren

1. Mac mit aktuellem macOS (für Xcode 16: macOS 14.5 oder neuer; neuere Xcode-Versionen verlangen entsprechend neueres macOS).
2. **Xcode** aus dem Mac App Store installieren (ca. 10–15 GB) und einmal starten. Zusätzliche Komponenten bestätigen.
3. Unter *Xcode › Settings › Components* die **iOS-Plattform** installieren (für Simulator und Gerät).

## 2. Projekt öffnen

1. Den Projektordner `Pothos/` auf den Mac kopieren (z. B. per `git clone` oder AirDrop/ZIP).
2. `Pothos.xcodeproj` per Doppelklick öffnen.
3. Xcode lädt das lokale Swift Package **PothosKit** automatisch. Das kann beim ersten Öffnen einige Sekunden dauern.

**Alternative (Projektgenerator):** Lässt sich `Pothos.xcodeproj` nicht öffnen, erzeugst du das Projekt neu:

```bash
brew install xcodegen
cd Pothos
xcodegen generate
open Pothos.xcodeproj
```

## 3. Mit dem Apple-Account anmelden

*Xcode › Settings › Accounts › „+“ › Apple ID* und mit deinem Apple-Account anmelden. Ein kostenloser Account genügt. Xcode legt automatisch ein **Personal Team** an.

## 4. Personal Team auswählen

1. Im Projekt-Navigator auf **Pothos** (blaues Symbol) klicken.
2. Target **Pothos** › Reiter **Signing & Capabilities**.
3. **Automatically manage signing** aktiviert lassen.
4. Unter **Team** „*Dein Name* (Personal Team)“ wählen.
5. Bei den Test-Targets *PothosTests* und *PothosUITests* dasselbe Team auswählen, falls du Tests auf dem Gerät ausführen willst.

## 5. Eindeutigen Bundle Identifier konfigurieren

Bundle Identifier müssen weltweit eindeutig sein. Öffne `Config/Signing.xcconfig` und ersetze:

```
POTHOS_BUNDLE_ID = de.example.pothos
```

z. B. durch `de.deinname.pothos`. Optional kannst du dort auch `DEVELOPMENT_TEAM = ABCDE12345` eintragen (Team-ID unter *Xcode › Settings › Accounts › Team*). Lokale, nicht versionierte Overrides gehören in `Config/Signing.local.xcconfig`.

> Hast du die Bundle-ID stattdessen direkt in Xcode geändert, gilt der Wert aus Xcode.

## 6. iPhone mit dem Mac verbinden

1. iPhone per USB-C-Kabel verbinden und entsperren.
2. „Diesem Computer vertrauen?“ → **Vertrauen**, Code eingeben.
3. Nach der ersten Einrichtung funktioniert die Verbindung auch per WLAN (*Window › Devices and Simulators › Connect via network*).

## 7. Developer Mode aktivieren (einmalig)

Ab iOS 16 ist das für selbst signierte Apps erforderlich:

1. Einmal in Xcode versuchen, auf dem iPhone zu starten. Danach erscheint der Menüpunkt.
2. iPhone: *Einstellungen › Datenschutz & Sicherheit › Entwicklermodus* → **an**.
3. Neustart bestätigen, nach dem Neustart „Aktivieren“ wählen und Code eingeben.

## 8. iPhone als Build-Ziel wählen

Oben in der Xcode-Toolbar im Ziel-Menü (neben dem Schema **Pothos**) dein iPhone auswählen, z. B. „iPhone 17 Pro“.

## 9. Kompilieren und installieren

1. **Product › Run** (⌘R).
2. Beim ersten Start auf dem iPhone erscheint ggf. „Nicht vertrauenswürdiger Entwickler“:
   *Einstellungen › Allgemein › VPN & Geräteverwaltung › Entwickler-App* → **Vertrauen**.
3. App erneut starten.

## 10. Berechtigungen erteilen

| Berechtigung | Wann gefragt | Wofür | Ohne Erlaubnis |
|---|---|---|---|
| Mitteilungen | Im Onboarding (nach Erklärung) oder in *Einstellungen › Erinnerungen* | Rituale, Reviews, Fristen | App funktioniert vollständig, nur ohne Erinnerungen |
| Face ID | Beim Aktivieren der App-Sperre / Finanzen | Schutz vor fremden Blicken | Sperre nicht verfügbar |
| Kamera | Beim ersten ISBN-Scan | Barcode-Scan | Manuelle Eingabe oder Suche |
| Fotos | Keine Abfrage (PhotosPicker) | Cover, Journalbilder | – |
| Apple Health | Nur wenn aktiviert, siehe CAPABILITIES.md | Trainings, Gewicht, Schlaf lesen | Manuelle Erfassung |

## 11. Aktualisieren und erneut signieren

- **Neue Version installieren:** Projekt auf dem Mac aktualisieren, iPhone verbinden, ⌘R. Die Daten bleiben erhalten, solange die **Bundle-ID gleich bleibt**.
- **Kostenloser Account:** Die Signatur ist **7 Tage** gültig. Danach startet die App nicht mehr (Daten bleiben erhalten!). Lösung: iPhone verbinden und in Xcode erneut ⌘R ausführen, dann ist die App wieder 7 Tage gültig.
- **Bezahlte Mitgliedschaft:** Provisioning Profiles für Entwicklung sind **ein Jahr** gültig.

## 12. Daten vor größeren Updates sichern

1. In der App: *Einstellungen › Daten, Backup & Export › Vollständiges Backup exportieren (JSON)* → in **Dateien / iCloud Drive** sichern.
2. Zusätzlich erstellt PÓTHOS automatisch tägliche lokale Backups und vor jedem Import eine Sicherung (siehe [BACKUP.md](BACKUP.md)).
3. **Niemals die Bundle-ID ändern**, ohne vorher ein Backup zu exportieren. Eine neue Bundle-ID bedeutet eine neue, leere App.

---

## Einschränkungen des kostenlosen Apple-Developer-Accounts

| Thema | Kostenloses Personal Team | Apple Developer Program (99 USD/Jahr) |
|---|---|---|
| Gültigkeit der Installation | 7 Tage, danach neu installieren | 1 Jahr (Development), TestFlight 90 Tage pro Build |
| Anzahl Apps | max. 3 selbst signierte Apps gleichzeitig pro Gerät | unbegrenzt |
| App IDs | max. 10 neue App IDs pro 7 Tage | unbegrenzt |
| Lokale Benachrichtigungen, Face ID, Kamera | ✅ | ✅ |
| HealthKit | nicht garantiert, siehe CAPABILITIES.md | ✅ |
| App Groups (Widgets) | nicht garantiert | ✅ |
| iCloud / CloudKit, Push | ❌ | ✅ |
| TestFlight | ❌ | ✅ |

Alle Kernfunktionen von PÓTHOS laufen mit dem kostenlosen Account. Optionale Capabilities (HealthKit, Widgets) sind **standardmäßig deaktiviert** und blockieren den regulären Build nicht.

## Längerfristige private Nutzung

- **Kostenlos:** wöchentlich per Xcode neu signieren (Daten bleiben erhalten). Bequem ist es, das iPhone einmal pro Woche an den Mac zu hängen.
- **Apple Developer Program:** jährliche Signierung, zusätzlich TestFlight für Over-the-Air-Updates.
- Es gibt **keine** legitime dauerhafte Umgehung von Apples Signierungsmechanismen. Werkzeuge, die das versprechen, werden hier bewusst nicht empfohlen.

## TestFlight (optional, nur mit bezahlter Mitgliedschaft)

1. In App Store Connect eine App mit deiner Bundle-ID anlegen (sie wird **nicht** veröffentlicht).
2. In Xcode: *Product › Archive* → *Distribute App* → *TestFlight & App Store* → Upload.
3. In App Store Connect unter *TestFlight* dich selbst als internen Tester hinzufügen.
4. TestFlight-App auf dem iPhone installieren, Build laden.
5. Ein TestFlight-Build ist **90 Tage** gültig. Für interne Tester ist keine Beta-Prüfung durch Apple nötig.

## Abgelaufenes Provisioning Profile

Symptom: Die App startet nicht oder schließt sich sofort. Lösung:

1. iPhone verbinden, in Xcode das Gerät auswählen, ⌘R.
2. Falls nötig: *Signing & Capabilities* → Team erneut wählen bzw. „Try Again“.
3. Die Daten bleiben erhalten, weil Bundle-ID und App-Container gleich bleiben.

## Signing-Fehler

| Meldung | Lösung |
|---|---|
| „Failed to register bundle identifier“ / „is not available“ | Bundle-ID ist vergeben → in `Config/Signing.xcconfig` eine andere, eindeutige ID wählen |
| „No profiles for … were found“ | Team auswählen, *Automatically manage signing* aktivieren, ggf. Gerät neu verbinden |
| „Maximum number of apps for free development profiles“ | Eine andere selbst signierte App vom iPhone löschen (max. 3) |
| „Developer Mode disabled“ | Schritt 7 |
| „Untrusted Developer“ | Schritt 9.2 |
| „Provisioning profile doesn't include the HealthKit/App Groups entitlement“ | Optionale Capability wurde aktiviert, die dein Account nicht unterstützt → wieder entfernen, siehe CAPABILITIES.md |

## Wechsel des iPhones

1. Auf dem alten iPhone: **Backup exportieren** (JSON) → iCloud Drive / Dateien.
2. Neues iPhone: entweder per iCloud-/Finder-Gerätebackup wiederherstellen (der App-Container wird mitgesichert, sofern die App mit derselben Bundle-ID neu installiert wird), **oder** PÓTHOS per Xcode installieren und unter *Einstellungen › Daten › Backup importieren* die JSON-Datei laden (Modus „Ersetzen“).
3. Benachrichtigungen erneut erlauben, Face ID ggf. neu aktivieren.

## Datenmigrationen

- Das Datenschema ist versioniert (siehe [ARCHITECTURE.md](ARCHITECTURE.md), ADR-002). Neue App-Versionen migrieren gespeicherte Daten beim Start automatisch und verlustfrei. Nicht lesbare Datensätze bleiben unverändert erhalten.
- Vor großen Updates trotzdem immer ein Backup exportieren.
- Ältere Backups lassen sich in neueren App-Versionen importieren. Backups aus **neueren** Versionen werden von älteren Versionen mit klarer Meldung abgelehnt.

## Erster Build: Fehler beheben

Da die iOS-Oberfläche ohne Xcode geschrieben wurde, können beim ersten Build vereinzelt Compilerfehler auftreten, typischerweise Kleinigkeiten in SwiftUI-Signaturen.

1. In Xcode im **Issue Navigator** (⌘5) die Fehler ansehen.
2. Meist zeigt Xcode einen **Fix-it** an, der sich per Klick übernehmen lässt.
3. Der Kern (PothosKit) ist unabhängig getestet: `cd PothosKit && swift test` muss grün sein.
4. Hilfreich: **Product › Clean Build Folder** (⇧⌘K) und Xcode neu starten, falls das lokale Package nicht erkannt wird.

## Tests ausführen

```bash
# Kern (macOS oder Linux)
cd PothosKit && swift test

# App + UI-Tests im Simulator (macOS)
xcodebuild test -project Pothos.xcodeproj -scheme Pothos \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```
