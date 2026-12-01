# PÓTHOS – The Art of Becoming

> *Träume wie Alexander. Denke wie Aristoteles. Handle mit Entschlossenheit. Beherrsche dich wie Machiavelli.*

PÓTHOS (πόθος – die Sehnsucht nach dem noch Unerreichten) ist eine native iOS-App, die als persönliches Betriebssystem für Lebensstrategie, Charakterentwicklung und tägliche Disziplin dient. Sie läuft lokal, offline und ohne Konto. Gebaut ist sie für die private Installation per Xcode auf dem eigenen iPhone.

![App-Icon](tools/icon/AppIcon-1024.png)

## Inhalt

| Bereich | Funktionen |
|---|---|
| **Heute** | Dashboard, das sich nach Tageszeit und Check-in-Status richtet: Tagesmission, 3 Prioritäten (mit Zielbezug), Gewohnheiten mit Ein-Tipp-Erfassung, nächste strategische Handlung samt Zielkette, Fokus (Woche/Quartal), Lesen, Meilensteine, fällige Aufgaben, 90-Tage-Programm, Herausforderung, Mentor, Manifest, Impuls, Tagesnotiz |
| **Rituale** | Morgen-Check-in (Kurz/Ausführlich, 10 Fragen), Abendreflexion (12 Fragen, optionale 1–10-Bewertungen in 7 Dimensionen), Verlauf mit Energiekurve |
| **Strategie** | Lebensvision und Future Self je Zeithorizont (Alter und Jahr), Vergleich Current → Future Self mit Lückenanalyse, Ziel-Portfolio (Filter, Drag-and-drop, Statuslogik, Warnung bei Überlast), Zielhierarchie und Rückwärtsplanung, Abhängigkeiten mit Zyklusprüfung, Roadmap (Hierarchie und Gantt), Meilensteine, transparentes Priorisierungs-Scoring, Identität (versioniert), Werte, Manifest (versioniert), Lebensbereiche, erweiterbare Zeithorizonte |
| **Entwicklung** | Gewohnheiten (6 Tracking-Arten, aufbauen/reduzieren, flexible Frequenzen, Pausen, bewusstes Auslassen, Zielhistorie, Heatmap, 30/90/365-Tage-Statistik), Charakter (20 Dimensionen, Radar mit Ausgangs-, Ist- und Zielzustand, Selbsteinschätzung getrennt von Aktivität), Herausforderungen (27 Vorlagen + eigene), 90-Tage-Programm, Körper (Training, Gewicht, Schlaf, Apple Health optional), Mentor, Aufgaben |
| **Bibliothek** | Bücher (gedruckt, E-Book, Hörbuch), Lesesessions mit Timer, Fortschritt und Prognose des Abschlussdatums, Notizen und Zitate mit Seitenangabe, Reflexion nach dem Lesen (Wissen → Handlung), Open-Library-Suche und ISBN-Barcode-Scan (optional), kuratierte Startbibliothek (23 Bücher), Wissensdatenbank mit Volltextsuche, Tags, Verknüpfungen und Wiederholungsintervallen |
| **Chronik** | Journal (12 Arten, Zeitleiste und Kalender, Bilder, Favoriten, Tags, Markdown-Export), An diesem Tag, Wochen-/Monats-/Quartals-/Jahresreview mit automatischer Statistik, Jahresbericht als PDF und Markdown, Analytik (Säulen-Scores, Activity Index mit offengelegter Berechnung, 10 Zeiträume, Diagramme) |
| **Weitere** | Entscheidungsjournal (Matrix, 5 Denkmodelle, Review mit Trennung Prozess/Ergebnis), Karriere (Kompetenzmatrix, Erfolgsjournal, Weiterbildung), Finanzen (Face-ID-geschützt, Vermögensstände, FI-Rechner, hypothetische Szenarien), lokale Benachrichtigungen (Snooze, Deep Links), Face-ID-App-Sperre, Sichtschutz, JSON-Backup und -Import, CSV/Markdown-Export, automatische lokale Backups, Rückgängig beim Löschen |

## Projektstruktur

```
Pothos/                      iOS-App (SwiftUI, SwiftData, Charts, UserNotifications …)
  App/                       Einstieg, Container, Router, Root-View
  Core/                      DesignSystem, Persistence (SwiftData), Services, Utilities
  Features/                  Dashboard, CheckIns, Habits, Goals, LifeStrategy, Character,
                             Programme, Library, Knowledge, Journal, Reviews, Analytics,
                             Decisions, Career, Finance, Onboarding, Settings
  Resources/                 Assets (App-Icon), Localizable.xcstrings (de/en)
PothosKit/                   Plattformunabhängiger Kern (Swift Package, Foundation only)
  Sources/PothosKit/         Modelle, Store, Engines, Backup, Seed-Daten
  Tests/PothosKitTests/      62 XCTest-Tests
PothosTests/                 App-Tests (SwiftData, Benachrichtigungen, PDF, Backup)
PothosUITests/               UI-Tests (Onboarding, Tabs, Check-in, Gewohnheit, Ziel)
PothosWidgets/               Optionale Widgets (Phase 4, eigenes Target via XcodeGen)
Pothos.xcodeproj             Xcode-Projekt (Xcode 16+)
project.yml                  XcodeGen-Spezifikation (reproduzierbarer Projektgenerator)
Config/                      Signing.xcconfig (Bundle-ID), optionale Entitlements
tools/                       App-Icon-Generator, String-Catalog-Generator
```

## Schnellstart

1. Mac mit **Xcode 16 oder neuer** (empfohlen: aktuelle Version), iPhone mit iOS 18+.
2. In `Config/Signing.xcconfig` eine eindeutige `POTHOS_BUNDLE_ID` eintragen (z. B. `de.deinname.pothos`).
3. `Pothos.xcodeproj` öffnen → Target *Pothos* → *Signing & Capabilities* → *Team*: dein Personal Team.
4. iPhone verbinden, als Ziel auswählen, ▶︎ drücken.

Die ausführliche Anleitung, auch zu Developer Mode, abgelaufenen Profilen, TestFlight und Gerätewechsel, steht in **[INSTALLATION.md](INSTALLATION.md)**.

**Direkt ansehen und installieren:**
- Screenshots (automatisch aus dem Simulator): https://github.com/jensnehmer25-jpg/pothos/tree/screenshots
- Neueste App-Datei (`.ipa`) zum Installieren per Sideloadly: https://github.com/jensnehmer25-jpg/pothos/releases/tag/latest-build

**Kein Mac vorhanden?** Mit einem Windows-Laptop baut ein Cloud-Mac (GitHub Actions) die App. Installiert wird über Sideloadly (kostenlos) oder TestFlight. Siehe **[WINDOWS.md](WINDOWS.md)**.

## Dokumentation

| Datei | Inhalt |
|---|---|
| [INSTALLATION.md](INSTALLATION.md) | Installation über Xcode, Signierung, Updates, Fehlerbehebung |
| [WINDOWS.md](WINDOWS.md) | Ohne Mac: Cloud-Build, Sideloadly, TestFlight |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Architektur, Architekturentscheidungen (ADRs), Regeln der Engines |
| [DATA_MODEL.md](DATA_MODEL.md) | Alle Entitäten, Felder, Beziehungen, Eindeutigkeit, Löschregeln |
| [BACKUP.md](BACKUP.md) | Backup-Format, Wiederherstellung, Konfliktstrategie, Migration |
| [PRIVACY.md](PRIVACY.md) | Datenschutz und Datensicherheit |
| [CAPABILITIES.md](CAPABILITIES.md) | Optionale Capabilities: HealthKit, App Groups, Widgets, iCloud |
| [TESTING.md](TESTING.md) | Teststrategie, ausgeführte Tests, Akzeptanzkriterien |
| [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) | Bekannte Einschränkungen |
| [ROADMAP.md](ROADMAP.md) | Entwicklungsphasen und Status |
| [CHANGELOG.md](CHANGELOG.md) | Versionshistorie |

## Verifikationsstatus

Bei jedem Hochladen auf GitHub baut und testet die CI (`.github/workflows/ci.yml`) das Projekt auf echten Apple-Rechnern (Xcode 16.4, iOS-18-Simulator „iPhone 16 Pro“):

| Prüfung | Ergebnis |
|---|---|
| Build der iOS-App (Simulator und Gerät, Debug und Release) | ✅ |
| PothosKit-Tests (Linux und macOS) | ✅ 62/62 |
| App-Tests (SwiftData, Benachrichtigungen, Router, PDF, Backup) | ✅ 8/8 |
| UI-Tests (Onboarding, Tabs, Morgen-Check-in, Gewohnheit, Ziel) | ✅ 5/5 |
| Unsignierte `.ipa` als Download | ✅ |

Noch nicht geprüft ist das Verhalten auf einem echten iPhone: Zustellung von Benachrichtigungen, Face ID, Kamera und Apple Health. Siehe [TESTING.md](TESTING.md).

## Lizenz und Nutzung

Privates Projekt für den persönlichen Gebrauch. Keine Weitergabe von Daten, keine externen SDKs.
