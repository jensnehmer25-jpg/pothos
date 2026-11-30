# Backup & Wiederherstellung

## Überblick

| Art | Wann | Wo | Inhalt |
|---|---|---|---|
| **Manueller Export** | *Einstellungen › Daten › Vollständiges Backup exportieren* | Teilen-Menü: Dateien, iCloud Drive, AirDrop … | alle Datensätze + Medien |
| **Automatisches lokales Backup** | höchstens einmal täglich beim Wechsel in den Hintergrund | `Application Support/Pothos/Backups` (die neuesten 10) | alle Datensätze + Medien |
| **Sicherung vor Import** | automatisch vor jedem Import | wie oben (`…-before-import.json`) | aktueller Stand |
| **Sicherung vor Löschen** | automatisch vor „Alle Daten löschen“ | wie oben (`…-before-delete.json`) | aktueller Stand |
| **iOS-Gerätebackup** | iCloud-/Finder-Backup des iPhones | Apple | gesamter App-Container (inkl. Datenbank und lokaler Backups) |

> Lokale Backups liegen auf demselben Gerät. Gegen Geräteverlust schützt nur ein **exportiertes** Backup (z. B. iCloud Drive) oder ein iOS-Gerätebackup.

## Format (JSON, Schema 1)

```json
{
  "format": "pothos.backup",
  "schemaVersion": 1,
  "createdAt": "2026-11-30T18:00:00.000Z",
  "appVersion": "1.0.0 (1)",
  "recordCount": 1234,
  "records": [
    { "kind": "goal", "id": "UUID", "updatedAt": "…", "data": { "title": "…", "status": "active", … } }
  ],
  "media": [ { "name": "cover-UUID.jpg", "base64": "…" } ]
}
```

- `kind` ist der stabile Entitätstyp (siehe DATA_MODEL.md), `data` das unveränderte JSON-Dokument der Entität.
- Datumswerte im Format ISO 8601 (mit Sekundenbruchteilen), Kalendertage als `yyyy-MM-dd`.
- Medien (Buchcover, Journalbilder) sind Base64-kodiert enthalten, ohne Ordnerpfade.
- Lesbar und für Analysen mit jedem JSON-Werkzeug weiterverwendbar.

## Wiederherstellung

1. *Einstellungen › Daten › Backup importieren …* → Datei in der Dateien-App wählen.
2. **Prüfung:** Format, Schemaversion und jeder einzelne Datensatz werden validiert (dekodiert). Angezeigt werden Erstellungsdatum, App-Version, gültige, fehlerhafte und unbekannte Datensätze sowie die Medien.
3. **Modus wählen:**
   - **Zusammenführen** (Standard): Neue Datensätze werden ergänzt. Bei gleicher ID gewinnt die **neuere** Version (`updatedAt`), ältere werden übersprungen.
   - **Ersetzen:** Alle lokalen Daten werden durch das Backup ersetzt.
4. Vor dem Import wird **immer** automatisch eine Sicherung des aktuellen Stands erstellt.
5. Anschließend werden Eindeutigkeitsregeln erneut durchgesetzt (keine doppelten Check-ins oder Einträge).

Lokale Backups lassen sich unter *Einstellungen › Daten › Lokale Backups* direkt wiederherstellen oder exportieren.

## Konfliktstrategie

| Situation | Verhalten |
|---|---|
| ID existiert nicht | einfügen |
| ID existiert, Backup neuer | Backup-Version übernehmen |
| ID existiert, lokal neuer oder gleich | lokale Version behalten |
| Zwei Datensätze verletzen eine Eindeutigkeitsregel (z. B. zwei Check-ins am selben Tag) | die neuere bleibt, die ältere wird entfernt |
| Datensatz nicht dekodierbar | nicht importiert, im Bericht als fehlerhaft gelistet |
| Unbekannter `kind` (neuere App-Version) | nicht importiert, im Bericht gelistet |
| Backup mit höherer `schemaVersion` | Import abgelehnt: „Bitte aktualisiere die App“ |
| Medienname mit Pfadanteil (`/`, `..`) | ignoriert (Schutz vor Pfadmanipulation) |

## Migration

Backups älterer Schemaversionen werden beim Lesen mit denselben JSON-Migrationen (`SchemaMigrator`) auf die aktuelle Version gebracht wie die lokale Datenbank. Die Pipeline ist durch Tests abgedeckt (`testMigrationPipeline`).

## Weitere Exporte

- **CSV** (RFC 4180, UTF-8, Komma): Gewohnheits-Einträge, Ziele, Check-ins inkl. Bewertungen, Lesesessions, Bücher, Trainings, Körperwerte, Vermögensstände, Erfolge.
- **Markdown:** Journal (gesamt, gefiltert oder einzeln), Wissensdatenbank, Entscheidungen, Erfolgsjournal (für Mitarbeitergespräche und Bewerbungen), Reviews, Jahresbericht.
- **PDF:** Jahresbericht im Stil eines persönlichen Geschäftsberichts.

Exportdateien werden mit Dateischutz im temporären Ordner erzeugt und beim Wechsel in den Hintergrund entfernt.

## Kontrollierte vollständige Löschung

*Einstellungen › Daten › Alle Daten löschen …* verlangt die Eingabe „LÖSCHEN“. Vorher wird ein lokales Backup erstellt. Danach wird die Basiskonfiguration (Lebensbereiche, Horizonte, Eigenschaften …) neu angelegt. Um auch die lokalen Backups zu entfernen, löschst du die App vom iPhone.
