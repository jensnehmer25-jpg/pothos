# Tests & Verifikation

## Was tatsächlich ausgeführt wurde

| Prüfung | Werkzeug | Ergebnis |
|---|---|---|
| PothosKit kompilieren | Swift 6.1.3 (Linux, `swift build`) | ✅ ohne Fehler und Warnungen |
| PothosKit-Tests | `swift test` (XCTest, Linux) | ✅ **62 Tests, 0 Fehler** |
| Syntaxprüfung aller App-, Test- und Widget-Dateien | `swiftc -parse` | ✅ keine Syntaxfehler (~9.700 Zeilen) |
| Symbolprüfung | Skript: jeder verwendete Typ ist in App, PothosKit oder Apple-Framework definiert | ✅ |
| Xcode-Projektdatei | Parser `pbxproj` (Python), ID-/Referenzprüfung | ✅ 3 Targets, 43 Objekte, alle Referenzen aufgelöst |
| String Catalog | JSON-Validierung | ✅ 864 Schlüssel, 402 englisch übersetzt |
| App-Icon | gerendert (Chromium) und visuell geprüft | ✅ 1024×1024, Varianten dark/tinted |

## Was noch nicht ausgeführt werden konnte

In der Entwicklungsumgebung standen **weder macOS noch Xcode** zur Verfügung. Deshalb gilt:

- Die iOS-App (SwiftUI, SwiftData, UserNotifications, LocalAuthentication, Charts, VisionKit, HealthKit, PDF) wurde **nicht kompiliert**. Typprüfungsfehler in SwiftUI-Code sind möglich (siehe INSTALLATION.md › „Erster Build: Fehler beheben“).
- `PothosTests` (8 App-Tests) und `PothosUITests` (5 UI-Tests) wurden **nicht ausgeführt**.
- Laufzeitverhalten auf dem iPhone (Benachrichtigungszustellung, Face ID, Kamera, Health) ist **nicht** geprüft.

## Abgedeckte Logik (PothosKit, ausgeführt)

| Bereich | Tests |
|---|---|
| Tage & Kalender | Parsing, Julianische Tageszahl (3.000 Wochen), Wochentage, Monats-/Jahres-/Schaltjahresgrenzen, Monatsaddition mit Kappung, ISO-Wochen (53. Woche), **Sommerzeitbeginn (23 h) und -ende (25 h)**, **Zeitzonenwechsel**, Bereiche |
| Gewohnheiten | Serien (laufender Tag bricht nicht), Werktage, **Pausen ohne negative Wirkung**, bewusstes Auslassen neutral, **×/Woche** inkl. laufender Woche, anteiliges Soll bei Teilpause, **×/Monat über den Jahreswechsel**, Reduzieren-Gewohnheiten, Teilerfüllung, **Zielhistorie**, Starttag, fehlende Daten → keine Quote |
| Store | alle Entitätsarten registriert, **keine doppelten Habit-Logs**, **Duplikate in der DB werden beim Laden bereinigt**, **Check-ins eindeutig je Tag**, automatische Ritual-Gewohnheiten, **Daten überleben App-Neustart**, fehlgeschlagene Schreibvorgänge werden wiederholt, **Rückgängig inkl. Kaskade**, Ziel-Löschkaskade, **Ziel-Historie**, Lesesessions/Buchabschluss/Hörbuch, Identitäts-Versionierung, Manifest-/Vision-Versionen, Zielhistorie von Gewohnheiten, Seeding idempotent, **keine erfundenen Buch-Metadaten**, Beispieldaten separat entfernbar, Wissens-Wiederholung, 90-Tage-Programm mit Pause |
| Ziele | Zahlenfortschritt (auch fallende Ziele), Meilensteine/Unterziele, Zyklusschutz (Hierarchie und Abhängigkeiten), Gesundheit/Vorschläge **ohne Änderung des Ziels**, Score 0–100, Überlastwarnung |
| Lesen & Finanzen | Statistik, Abschlussprognose (inkl. zu wenig Daten), Jahresziel, Szenarien (0 % / Rendite / Inflation), FI-Zahl, Randfälle |
| Backup | **vollständiger Round-Trip (Ersetzen)** über alle Entitätsarten, **Zusammenführen (neuer gewinnt)**, ungültige Dateien, neuere Schemaversion, fehlerhafte und unbekannte Datensätze, **Pfadmanipulation bei Medien**, **Migrationspipeline**, unlesbare Datensätze bleiben erhalten, CSV-Escaping, alle CSV-Exporte, Markdown-Jahresbericht |
| Benachrichtigungen | Standardzeiten laut Spezifikation (7:00, 21:00, So 18:00, Monats-/Quartalsende, 31.12.), stabile und eindeutige IDs, vergangene/deaktivierte entfallen, **deterministisch und auf ≤ 60 begrenzt**, Vorlauf für Fristen, Wochentag-Abbildung, Deep-Link-Round-Trip |
| Analytik & Mentor | nur fällige Daten, keine Daten ≠ Misserfolg, Neuverteilung der Gewichte, heutiger Abend nicht erwartet, Mentor-Regeln nur mit echten Daten und Datengrundlage, deterministische Herausforderung, Ablehnung respektiert, Review-Perioden, „An diesem Tag“ |

Ausführen: `cd PothosKit && swift test` (macOS mit Xcode oder Linux mit Swift ≥ 6.0).

## App- und UI-Tests (auf dem Mac auszuführen)

- `PothosTests`: SwiftData-Round-Trip und Neustart (In-Memory-Container), Restore über `replaceAll`, Benachrichtigungs-Trigger (Wochentag, Einmal-Termine), Router/Deep Links, ISBN-Normalisierung, PDF-Erzeugung, Backup-Datei schreiben und lesen, App-Group-ID.
- `PothosUITests`: Onboarding überspringen, alle Tabs, Morgen-Check-in (Kurzversion), Gewohnheit anlegen und abhaken, Ziel anlegen. Die App startet dabei mit `-uitesting` (In-Memory-Daten, echte Daten bleiben unberührt).

```bash
xcodebuild test -project Pothos.xcodeproj -scheme Pothos -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

## Akzeptanzkriterien der ersten Version (Abschnitt 33)

Legende: **T** = durch ausgeführten Test (PothosKit) belegt · **I** = implementiert, Prüfung auf dem iPhone ausstehend · **D** = dokumentiert

| Kriterium | Status | Nachweis / Prüfung |
|---|---|---|
| App öffnen und Profil konfigurieren | I | Onboarding Schritt 1, Einstellungen › Profil |
| Persönliche Werte definieren | I (+T Persistenz) | Strategie › Werte; Reihenfolge, Bedeutung, eigene Werte |
| 5-, 10- und 20-Jahres-Vision erstellen | I (+T Versionen) | Strategie › Lebensvision & Future Self |
| Lang- und kurzfristige Ziele anlegen | I (+T Hierarchie) | Strategie › Ziel-Portfolio, Horizonte |
| Ziele bearbeiten, Fortschritt dokumentieren | T + I | `testGoalHistoryAndCompletionDate`, Zieldetail |
| Tägliche Gewohnheiten erstellen | T + I | `testHabitTargetChangesAreRecorded`, Entwicklung › Gewohnheiten |
| Gewohnheiten abhaken, vergangene Einträge ansehen | T + I | `testHabitLogsAreUniquePerDay`, Detail: Heatmap, Einträge, Nachtragen |
| Morgen-Check-in | T + I | `testCheckInsAreUniquePerDayAndCompleteHabits` |
| Abend-Check-in | T + I | ebd. |
| Tagesmission festlegen | T + I | ebd. (Mission im Tagesplan) |
| Bücher hinzufügen | I | Bibliothek › +, manuell/Suche/Scan |
| Lesesessions dokumentieren | T + I | `testReadingSessionsAdvanceBook`, Timer-Sheet |
| Lesefortschritt einsehen | T + I | `testReadingStatsAndProjection`, Statistik |
| Erkenntnisse zu Büchern speichern | I | Notizen/Zitate, Reflexion, Übernahme in Wissen |
| Lokale Erinnerungen konfigurieren | T + I | `NotificationPlannerTests`, Einstellungen › Erinnerungen |
| Today Dashboard sinnvoll nutzen | I | Heute-Tab |
| Historische Daten einsehen | T + I | Check-in-Verlauf, Journal, Analytik, An diesem Tag |
| Daten bleiben nach Neustart erhalten | **T** + I | `testDataSurvivesRestart`, App-Test mit SwiftData |
| Funktioniert ohne Internet | D + I | Netzwerk nur für optionale Buchsuche |
| Vollständiges Backup erstellen und importieren | **T** + I | `testFullRoundTripReplace`, `testMergeKeepsNewerVersions` |
| Keine kostenpflichtige API | D | keine externen Abhängigkeiten |
| Keine App-Store-Veröffentlichung nötig | D | INSTALLATION.md |
| Alle sichtbaren Bedienelemente funktionieren | I | jede Schaltfläche ist an eine Store-Operation oder Navigation gebunden; manuell prüfen |
| Installation verständlich dokumentiert | D | INSTALLATION.md |

### Prüfliste für das iPhone

1. Build in Xcode erfolgreich (ggf. Fix-its übernehmen).
2. Onboarding vollständig durchlaufen, dann in den Einstellungen erneut öffnen.
3. Morgen-Check-in → Dashboard zeigt Mission und Prioritäten, die Gewohnheit „Morgen-Check-in“ ist erfüllt.
4. Gewohnheit abhaken, Wert erfassen, auslassen, Pause anlegen → Detailstatistik.
5. Ziel mit Unterziel und Meilenstein anlegen → Roadmap, Gantt, „dient:“-Kette im Dashboard.
6. Buch per ISBN-Scan oder Suche anlegen, Session mit Timer, abschließen → Reflexion → Ziel/Gewohnheit ableiten.
7. Benachrichtigung testen (Einstellungen › Erinnerungen › Test), Tap öffnet den richtigen Bereich, Snooze.
8. Face-ID-Sperre aktivieren, App in den Hintergrund → Sperre und Sichtschutz.
9. Backup exportieren, Testdaten ändern, Backup importieren (Zusammenführen/Ersetzen).
10. App beenden (aus dem App-Switcher wischen), neu starten → Daten vorhanden.
11. Flugmodus → alle Funktionen außer der Buchsuche verfügbar.
12. Jahresbericht als PDF exportieren.
