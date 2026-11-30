# Architektur

## Überblick

```
┌──────────────────────────── iOS-App (Pothos) ────────────────────────────┐
│  Features (SwiftUI-Views)                                                  │
│   Dashboard · CheckIns · Habits · Goals · LifeStrategy · Character ·       │
│   Programme · Library · Knowledge · Journal · Reviews · Analytics ·        │
│   Decisions · Career · Finance · Onboarding · Settings                     │
│                         │ @Environment(PothosStore.self)                   │
│  Core                                                                      │
│   DesignSystem  (Theme, Komponenten, Radar/Heatmap/Gantt)                  │
│   Services      (Notifications, AppLock, BookSearch, Backup, PDF, Health,  │
│                  Media, Widgets)                                           │
│   Persistence   (SwiftDataBackend: versioniertes SwiftData-Schema)         │
└───────────────────────────────┬────────────────────────────────────────────┘
                                │ import PothosKit
┌───────────────────── PothosKit (Swift Package, Foundation only) ───────────┐
│  Models       Codable-Wertetypen (37 Entitätsarten), Enums, LocalDay       │
│  Persistence  PothosStore (@Observable), EntityCollection, Backends,       │
│               StoreOperations (Invarianten, Kaskaden, Historie)            │
│  Engines      Habit · Goal · Reading · Finance · Analytics · Mentor ·      │
│               Challenge · Review/OnThisDay/AnnualReport · Programme ·      │
│               NotificationPlanner · WidgetSnapshot                         │
│  Backup       BackupCodec (versioniert, Validierung, Migration),           │
│               CSV-/Markdown-Export                                         │
│  Seed         Fragenkataloge, Werte, Gewohnheiten, Eigenschaften,          │
│               Herausforderungen, Bücher, Impulse, 90-Tage-Programm (de/en) │
└────────────────────────────────────────────────────────────────────────────┘
```

Die Geschäftslogik liegt vollständig in **PothosKit**. Das Paket hängt nur von Foundation und Observation ab, kompiliert auf iOS, macOS und Linux und wird mit `swift test` geprüft. Die App-Schicht enthält ausschließlich UI und Plattformdienste.

## Architekturentscheidungen (ADRs)

### ADR-001 – Plattformunabhängiger Kern als Swift Package
**Kontext:** Zuverlässigkeit geht vor Funktionsumfang. Die Entwicklungsumgebung hatte kein Xcode.
**Entscheidung:** Modelle, Regeln, Persistenz-Orchestrierung, Backup und Planung liegen in `PothosKit`. Sie sind ohne UIKit/SwiftUI testbar.
**Folge:** 62 automatisierte Tests decken die kritische Logik ab (Tageswechsel, Sommerzeit, Zeitzonen, Duplikate, Backup, Migration, Benachrichtigungsplanung). Die UI bleibt dünn.

### ADR-002 – SwiftData als transaktionaler Dokumentspeicher
**Kontext:** SwiftData ist gefordert, aber Schemaänderungen und Migrationen mit vielen `@Model`-Klassen sind fehleranfällig. Datenverlust soll bestmöglich vermieden werden.
**Entscheidung:** SwiftData speichert ein einziges, stabiles Modell `RecordEntity(id, kind, schemaVersion, updatedAt, payload)`. Jede Domänen-Entität ist ein `Codable`-Wertetyp, der als JSON-Dokument gespeichert wird. Das SwiftData-Schema ist versioniert (`PothosSchemaV1` + `SchemaMigrationPlan`). Domänen-Änderungen werden über **getestete JSON-Migrationen** (`SchemaMigrator`) abgebildet, und zwar identisch für Datenbank und Backups.
**Folgen:**
- Ein Format für Datenbank, Backup und Import, ohne doppelte DTOs.
- Nicht dekodierbare oder aus neueren Versionen stammende Datensätze werden **nie gelöscht**, sondern unverändert aufbewahrt und mitgesichert.
- Beziehungen werden über stabile UUIDs abgebildet statt über SwiftData-Relationships. Kaskaden und Löschregeln sind explizit implementiert und getestet (siehe DATA_MODEL.md).
- `@Query` wird nicht verwendet. Der `PothosStore` hält die Daten im Speicher; Datenmengen einer Einzelperson liegen auch nach Jahren im niedrigen fünfstelligen Bereich.

### ADR-003 – Beobachtbarer In-Memory-Store mit Write-Through
`PothosStore` ist `@Observable` und `@MainActor`. Pro Entitätsart gibt es eine eigene `EntityCollection`. SwiftUI rendert daher nur die Views neu, die die geänderte Art lesen. Änderungen werden im selben Run-Loop-Durchlauf gebündelt und in das Backend geschrieben (`flush`). Schlägt ein Schreibvorgang fehl, bleiben die Änderungen ausstehend, werden erneut versucht und in der UI angezeigt. Beim Wechsel in den Hintergrund wird zusätzlich gespeichert.

### ADR-004 – Kalendertage statt Zeitstempeln
Tagesbezogene Daten (Gewohnheiten, Check-ins, Sessions, Pläne) speichern einen `LocalDay` (`yyyy-MM-dd`). Die Tagesarithmetik nutzt die Julianische Tageszahl und ist damit unabhängig von Sommerzeit und Zeitzonen. Ein am 30.11. in Berlin abgehakter Tag bleibt der 30.11., auch nach einer Reise nach New York. Getestet: Sommerzeitbeginn und -ende, Jahres-, Monats- und Schaltjahresgrenzen, ISO-Wochen.

### ADR-005 – Benachrichtigungen als reiner Plan
`NotificationPlanner` berechnet plattformunabhängig die vollständige Liste geplanter Mitteilungen mit stabilen IDs. Die App ersetzt bei jedem Start und jeder Datenänderung (entprellt) alle eigenen ausstehenden Mitteilungen. Das garantiert:
- keine Duplikate (stabile IDs, deterministischer Plan),
- Einhaltung des iOS-Limits von 64 (Kappung bei 60, Rituale zuerst, Einmal-Termine nach Datum),
- Termine „letzter Tag des Monats/Quartals“ als Einmal-Termine der nächsten Perioden,
- kalenderbasierte Trigger in lokaler Wanduhrzeit, die damit DST-sicher sind.

### ADR-006 – Transparente Scores, keine manipulative Gamification
Säulen-Scores und der PÓTHOS Activity Index sind gewichtete Mittel aus offengelegten Komponenten (Zähler/Nenner, Gewicht, Zeitraum). Nur **fällige** Einheiten zählen. Komponenten ohne Daten werden ausgelassen, ihre Gewichte neu verteilt, und sie gelten nicht als Misserfolg. Selbsteinschätzungen (Charakter-Radar) und dokumentierte Aktivitäten werden strikt getrennt angezeigt. Es gibt keine Punkte, Abzeichen oder Belohnungen für Serien.

### ADR-007 – Regelbasierter Mentor ohne KI-API
`MentorEngine` wertet 13 transparente Regeln über die erfassten Daten aus. Jeder Hinweis nennt seine Datengrundlage (`evidence`). Die vier Perspektiven sind philosophisch inspirierte Betrachtungsweisen, **keine Zitate oder Simulationen historischer Personen**. Für eine spätere KI-Integration ist der Hinweis-Typ (`MentorInsight`) die Schnittstelle. Eine externe API wäre nur nach ausdrücklicher Zustimmung und mit Schlüssel im Keychain vorgesehen (siehe ROADMAP).

### ADR-008 – Swift 5 Sprachmodus
App und Paket kompilieren im Swift-5-Sprachmodus (mit Swift-6-Compiler). Strikte Concurrency-Diagnosen würden ohne Xcode-Iteration unnötige Build-Risiken erzeugen. Die Nebenläufigkeit ist bewusst einfach gehalten: Store und UI arbeiten auf dem MainActor, Netzwerk und HealthKit asynchron.

### ADR-009 – Lokalisierung
Deutsch ist die Entwicklungssprache. UI-Texte stehen als `LocalizedStringKey` bzw. `String(localized:)` im Code und werden in `Localizable.xcstrings` gepflegt (402 englische Übersetzungen vorhanden, den Rest ergänzt Xcode als zu übersetzende Schlüssel). Inhalte aus PothosKit (Vorlagen, Mentor, Benachrichtigungen, Enum-Bezeichnungen) sind zweisprachig (`L(de, en)`) und folgen der Einstellung „Sprache der Inhalte“.

## Datenfluss

1. `PothosApp` → `AppBoot` → `AppContainer.bootstrap()`: SwiftData-Container (Application Support/Pothos, Datenschutzklasse *bis zur ersten Entsperrung*) → `SwiftDataBackend` → `PothosStore` (lädt, migriert, entfernt Duplikate) → Basis-Seed (idempotent).
2. Views lesen über `@Environment(PothosStore.self)` und schreiben über Domänenoperationen (`saveGoal`, `setHabitValue`, `saveMorningCheckIn` …).
3. `store.onChange` → Benachrichtigungen neu planen (entprellt), Widget-Snapshot beim Aktivieren und im Hintergrund.
4. Hintergrund: `flush`, tägliches lokales Backup, Widget-Snapshot, Aufräumen temporärer Exporte.

## Wichtige Regeln der Engines

**Gewohnheiten (`HabitEngine`)**
- Status je Tag: *nicht fällig, vor Start, Pause, bewusst ausgelassen, erfüllt, teilweise, offen (heute), verpasst*.
- Nur *erfüllt* und *verpasst* zählen in Quoten. Pausen, nicht fällige und ausgelassene Tage zählen nie negativ.
- Häufigkeiten pro Woche/Monat werden je Periode bewertet. Teilweise pausierte Perioden reduzieren das Soll anteilig (aufgerundet).
- Laufende Perioden (heute, diese Woche, dieser Monat) gelten nie als verpasst.
- Ziel- und Rhythmusänderungen werden mit Datum historisiert. Vergangene Tage werden mit der damals gültigen Vorgabe bewertet.
- Eindeutigkeit: höchstens ein Eintrag je Gewohnheit und Tag, durchgesetzt bei Schreibvorgang und Laden.

**Ziele (`GoalEngine`)**
- Fortschritt: abgeschlossen → Zielwert (auch fallende Ziele) → Meilensteine → Unterziele (Mittel, ohne verworfene) → manuell.
- Gesundheit: überfällig, gefährdet (Ist liegt > 20 Prozentpunkte unter dem zeitlichen Soll), blockiert, ohne nächsten Schritt. Statusänderungen werden **nur vorgeschlagen**, nie automatisch gesetzt.
- Hierarchie und Abhängigkeiten werden auf Zyklen geprüft. Beim Löschen wandern Unterziele zum übergeordneten Ziel.
- Priorisierung: gewichteter Score 0–100 mit sichtbarer Aufschlüsselung, Aufwand zählt invers.

**Lesen (`ReadingEngine`)**: Fortschritt nach Seiten, Hörbuchminuten oder manuell. Die Prognose des Abschlussdatums erscheint nur bei ausreichender Datenlage (mindestens 2 Sessions mit Fortschritt in 30 Tagen).

**Finanzen (`FinanceCalculator`)**: monatliche Verzinsung, Inflation, Sparratensteigerung. Ausgewiesen werden nominale und reale Werte. Alles ist ausdrücklich als hypothetisch gekennzeichnet.

## Sicherheit

- Face-ID-/Code-Sperre der Oberfläche (`LocalAuthentication`), automatische Sperre nach konfigurierbarer Zeit, eigener Schutz des Finanzbereichs, Sichtschutz im App-Switcher.
- iOS-Datenschutzklassen für Datenbank, Medien, Backups und Exporte.
- Netzwerkzugriff ausschließlich für die optionale Open-Library-Suche. Dabei wird nur der Suchbegriff übertragen.

## Erweiterbarkeit

- **Neue Entität:** `Codable`-Struct mit `PothosEntity`, Case in `EntityKind`, Collection im `PothosStore` und Eintrag in `EntityDecoder`. Der Test `testAllEntityKindsRegistered` sichert die Registrierung ab.
- **Neues Feld:** als Optional oder per Migration (`SchemaMigrator.steps[n]`) und `PothosSchema.currentVersion` erhöhen.
- **iCloud-Sync (später):** Das Record-Modell mit `updatedAt` und die Merge-Logik des Imports sind die Grundlage. Für CloudKit müsste `@Attribute(.unique)` entfallen (siehe ROADMAP).
