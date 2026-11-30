# Optionale Capabilities

Der Standard-Build von PÓTHOS benötigt **keine Entitlements**. Er funktioniert mit dem kostenlosen Personal Team. Die folgenden Funktionen sind optional und müssen bewusst aktiviert werden.

| Funktion | Capability | Standard | Kostenloses Konto | Ohne Capability |
|---|---|---|---|---|
| Lokale Benachrichtigungen | – (keine) | aktiv | ✅ | – |
| Face ID | – (nur Info.plist-Text) | aktiv | ✅ | – |
| Kamera / Barcode | – (nur Info.plist-Text) | aktiv | ✅ | – |
| Apple Health (lesen) | HealthKit | **aus** | nicht garantiert | Hinweis in der App, manuelle Erfassung funktioniert |
| Home-/Lock-Screen-Widgets | App Groups + Widget-Extension | **aus** (eigene Projektvariante) | nicht garantiert | App funktioniert normal; das Widget-Bridge-Modul tut nichts |
| iCloud-Synchronisation | iCloud/CloudKit | nicht implementiert | ❌ | – |
| Siri / Kurzbefehle / App Intents | – | nicht implementiert | ✅ | – |

> Welche Capabilities ein kostenloses Personal Team unterstützt, kann Apple ändern. Maßgeblich ist, was Xcode unter *Signing & Capabilities › + Capability* anbietet.

## HealthKit aktivieren

1. Target **Pothos** › *Signing & Capabilities* › **+ Capability** › **HealthKit** hinzufügen. Xcode legt die Entitlements-Datei an.
   (Alternativ `CODE_SIGN_ENTITLEMENTS = Config/Pothos.entitlements` setzen und die App-Group-Einträge daraus entfernen.)
2. Signiert das Projekt fehlerfrei, ist die Capability verfügbar.
3. In der App: *Einstellungen › Apple Health* einschalten → *Entwicklung › Körper › Aus Apple Health übernehmen*.
4. Gelesen werden die Trainings, das Körpergewicht und die Schlafdauer (Schlafphasen „schlafend“) der letzten 30 Tage. Bereits importierte Trainings werden anhand der Health-UUID nicht doppelt angelegt.

Ohne die Capability meldet die App beim Import: „Zugriff auf Apple Health nicht möglich. Ist die HealthKit-Capability aktiviert?“. Alles andere funktioniert unverändert.

## Widgets aktivieren (Phase 4)

Widgets benötigen eine **App Group**, über die die App einen datensparsamen Tages-Snapshot (`WidgetSnapshot`: Mission, Prioritäten, Gewohnheiten, aktuelles Buch, Fokusziel, nächster Meilenstein) an das Widget übergibt.

1. XcodeGen installieren: `brew install xcodegen`.
2. `xcodegen generate --spec project.widgets.yml` erzeugt das Projekt mit dem zusätzlichen Target **PothosWidgets** und den Entitlements `group.$(POTHOS_BUNDLE_ID)` für App und Widget.
3. Bei beiden Targets dein Team wählen und bauen.
4. Auf dem Home-Bildschirm lange drücken › **+** › „PÓTHOS – Heute“ (klein, mittel, groß) bzw. auf dem Sperrbildschirm (rechteckig, rund).

Die App schreibt den Snapshot beim Aktivieren und beim Wechsel in den Hintergrund. Ohne App Group ist `containerURL` `nil` und es passiert nichts.

## iCloud-Synchronisation (spätere Version)

Für eine optionale Synchronisation ist vorbereitet:
- Jeder Datensatz trägt `updatedAt`, und die Merge-Strategie „neuere Version gewinnt“ ist implementiert und getestet (Import-Modus *Zusammenführen*).
- Das stabile SwiftData-Modell `RecordEntity` kann über eine Schemaversion 2 CloudKit-kompatibel gemacht werden (ohne `@Attribute(.unique)`, mit Standardwerten).

Voraussetzung ist die kostenpflichtige Mitgliedschaft (CloudKit-Container).

## Siri, Kurzbefehle, Apple Watch

Nicht Teil dieser Version (siehe ROADMAP). Die Deep-Link-Struktur (`pothos://checkin/morning`, `pothos://review/weekly` …) ist die vorgesehene Schnittstelle für App Intents.
