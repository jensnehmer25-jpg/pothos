# Bekannte Einschränkungen

## Entwicklung & Build
- **Die iOS-App wurde ohne Xcode entwickelt und nicht kompiliert.** Der Kern (PothosKit) ist kompiliert und getestet, die App-Dateien sind syntaktisch geprüft. Beim ersten Build können einzelne SwiftUI-Typfehler auftreten, die in Xcode meist per Fix-it lösbar sind.
- Erforderlich ist **Xcode 16 oder neuer** (die Projektdatei nutzt synchronisierte Ordner, `objectVersion 77`). Für ältere Xcode-Versionen das Projekt per `xcodegen generate` erzeugen.
- Mindestversion **iOS 18**.

## Signierung
- Kostenloses Personal Team: Neusignierung alle **7 Tage** nötig, höchstens 3 eigene Apps pro Gerät.
- HealthKit und App Groups (Widgets) sind mit dem kostenlosen Konto nicht garantiert und daher standardmäßig deaktiviert.

## Funktionen
- **Widgets** existieren als separates, optionales Target (Phase 4) und sind im Standard-Projekt nicht enthalten.
- **iCloud-Synchronisation, Apple Watch, Siri/Kurzbefehle/App Intents und KI-Mentor** sind nicht implementiert, nur vorbereitet (siehe ROADMAP).
- Das URL-Schema `pothos://` wird intern für Benachrichtigungen und Mentor-Links genutzt, ist aber **nicht** im System registriert. Externe Links in die App funktionieren deshalb noch nicht.
- Die **Buchsuche** nutzt Open Library. Metadaten sind dort unvollständig oder je Ausgabe verschieden. Seitenzahlen aus der Titelsuche sind Medianwerte über Ausgaben und daher mit „≈“ gekennzeichnet. ISBN werden nur bei ISBN-Suche übernommen.
- **Barcode-Scan** benötigt ein Gerät mit A12-Chip oder neuer (iPhone 17 Pro ✓).
- **Apple Health:** Import nur auf Knopfdruck (keine Hintergrundsynchronisation). Schlafdauer wird dem Aufwachtag zugeordnet.
- **Analytik:** Ab etwa 120 Tagen Zeitraum werden Diagramme monatlich statt wöchentlich gebündelt. Scores sind dokumentierte Aktivitätsmaße, keine psychologischen Messungen.
- **PDF-Export** gibt es für den Jahresbericht, andere Berichte als Markdown/CSV.
- **Lokalisierung:** Deutsch vollständig. Englisch ist technisch vorbereitet: 402 von 864 UI-Schlüsseln sind übersetzt, alle Vorlagen, Mentor-Texte und Benachrichtigungen sind zweisprachig. Die Oberflächensprache folgt der iOS-Spracheinstellung der App, die Inhaltssprache der App-Einstellung.
- **Daten im Speicher:** Der Store hält alle Daten im Arbeitsspeicher. Das ist für persönliche Datenmengen über viele Jahre unkritisch (geschätzt < 50 MB), aber nicht für Massendaten ausgelegt.
- **Sperre:** Die Face-ID-Sperre schützt die Oberfläche. Eine zusätzliche App-eigene Verschlüsselung der Daten findet nicht statt (siehe PRIVACY.md).
- **Benachrichtigungen:** iOS begrenzt geplante Mitteilungen auf 64. PÓTHOS plant höchstens 60 und erneuert den Plan bei jedem Start. Wird die App sehr lange nicht geöffnet, fehlen ggf. spätere Monats-/Quartalstermine (die nächsten 2–3 sind immer geplant). Focus-Modi können die Zustellung unterdrücken.
- **Rückgängig** gibt es für Löschungen (ca. 6 Sekunden). Bearbeitungen lassen sich über Historie und frühere Fassungen nachvollziehen, aber nicht per Tastendruck zurücknehmen.
