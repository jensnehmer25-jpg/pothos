# Changelog

## [1.0.1] – 2026-12-01

- Erster vollständiger Build mit Xcode 16.4 über GitHub Actions: App, 62 Kern-, 8 App- und 5 UI-Tests grün.
- Behoben: fehlende `public`-Freigabe von `LocalDay.pad`.
- Behoben: ein vom Systemdatum abhängiger Test.
- UI-Test öffnet den Morgen-Check-in robuster über das Dashboard.
- CI erzeugt eine unsignierte `.ipa` (für Sideloadly) und Screenshots der Hauptbildschirme.
- Beispieldaten ergänzt: Beispielbuch mit Lesesessions, Selbsteinschätzungen und Trainings, weiterhin separat entfernbar.
- Export-Compliance-Schlüssel gesetzt (nur HTTPS, `ITSAppUsesNonExemptEncryption = NO`).
- Neue Anleitung WINDOWS.md für die Nutzung ohne Mac.

## [1.0.0] – 2026-11-30

Erste vollständige Version (Phasen 1–3, Phase 4 teilweise).

### Kern (PothosKit)
- 37 versionierte Entitätsarten als `Codable`-Wertetypen, `LocalDay` (DST-/zeitzonensicher).
- `PothosStore`: beobachtbarer In-Memory-Store mit Write-Through, Duplikatbereinigung, Rückgängig mit Kaskaden, Erhalt unlesbarer Datensätze, Wiederholung fehlgeschlagener Schreibvorgänge.
- Engines: Gewohnheiten, Ziele, Lesen, Finanzen, Analytik, Mentor (13 Regeln), Herausforderungen, Reviews, „An diesem Tag“, Jahresbericht, 90-Tage-Programm, Benachrichtigungsplanung, Widget-Snapshot.
- Backup-Codec (Schema 1) mit Validierung, Migration, Merge-/Replace-Import; CSV- und Markdown-Export.
- Zweisprachige Vorlagen: Identitäts-, Ritual-, Review-, Entscheidungs- und Reflexionsfragen; 16 Werte, Manifest-Entwurf, 10 Lebensbereiche, 10 Zeithorizonte, 12 Startgewohnheiten, 20 Charakterdimensionen, 27 Herausforderungen, 23 Bücher mit kritischer Einordnung, 10 Kompetenzen, 14 Missionsvorlagen, 20 Impulse, 39 Programmaufgaben.
- 62 Tests.

### iOS-App
- SwiftUI-Oberfläche mit 5 Tabs, Onboarding, Dashboard, allen Modulen der Spezifikation.
- SwiftData-Backend (versioniertes Schema, Migrationsplan), Datenschutzklassen.
- Lokale Benachrichtigungen mit Snooze und Deep Links, Testbenachrichtigung.
- Face-ID-/Code-Sperre, automatische Sperre, Finanzschutz, Sichtschutz.
- Open-Library-Suche, ISBN-Barcode-Scan (VisionKit), Cover per PhotosPicker.
- PDF-Jahresbericht, Teilen über das native Share Sheet, Import über die Dateiauswahl.
- Apple-Health-Import (optional), Widget-Extension (optional).
- App-Icon (inkl. Dark/Tinted), String Catalog (de/en).
