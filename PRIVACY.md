# Datenschutz & Datensicherheit

PÓTHOS speichert sehr persönliche Informationen: Ziele, Reflexionen, Entscheidungen, Finanzen und Zukunftspläne. Deshalb ist die App **local-first** und **offline-first**.

## Grundsätze

- **Alle Daten bleiben auf deinem iPhone.** Es gibt keinen Server, kein Konto und keine Cloud-Pflicht.
- **Keine Werbung, keine Tracking- oder Analyse-SDKs, keine Abhängigkeiten von Drittanbietern.** Das Projekt nutzt ausschließlich Apple-Frameworks und den eigenen Kern PothosKit.
- **Kein Abonnement, keine kostenpflichtige API.**
- **Netzwerkzugriff ausschließlich für die optionale Buchsuche** (Open Library: `openlibrary.org`, `covers.openlibrary.org`). Übertragen werden nur der eingegebene Suchbegriff bzw. die ISBN und ein generischer User-Agent. Lesegewohnheiten, Notizen oder Journaldaten werden nie übertragen. Die Buchsuche lässt sich in den Einstellungen abschalten.
- **Mentor ohne KI-Dienst:** Hinweise entstehen lokal aus festen Regeln. Persönliche Daten verlassen das Gerät nicht.
- **Apple Health (optional):** nur lesend, nur nach ausdrücklicher Zustimmung, nur Trainings, Körpergewicht und Schlafdauer. Es werden keine medizinischen Diagnosen gestellt.

## Technische Schutzmaßnahmen

| Maßnahme | Umsetzung |
|---|---|
| iOS-Datenverschlüsselung | Datenbank, Medien und Backups mit Datenschutzklasse *Complete Until First User Authentication*, Exporte mit *Complete* |
| App-Sperre | optional mit Face ID / Touch ID / Gerätecode (`LocalAuthentication`), automatische Sperre nach 0–60 Minuten |
| Finanzbereich | standardmäßig zusätzlich durch Face ID geschützt, wird beim Verlassen wieder gesperrt |
| Sichtschutz | Inhalt wird im App-Switcher verdeckt (Standard: an) |
| Exporte | temporäre Dateien mit Dateischutz, beim Wechsel in den Hintergrund gelöscht |
| Import | Validierung jedes Datensatzes, Schutz vor Pfadmanipulation bei Medien |
| Zugangsdaten | Die App speichert derzeit keine Zugangsdaten. Für eine spätere, ausdrücklich konfigurierte KI-API ist die Ablage im **Keychain** vorgesehen (siehe ROADMAP). |

### Was die Face-ID-Sperre ist und was nicht

Die Sperre schützt die **Benutzeroberfläche** vor fremden Blicken. Die Daten auf dem Gerät sind durch die **iOS-Datenverschlüsselung** geschützt, die an deinen Gerätecode gebunden ist. PÓTHOS fügt **keine zusätzliche, eigene Verschlüsselungsschicht** hinzu. Wer dein entsperrtes Gerät samt Code besitzt oder ein unverschlüsseltes Mac-Backup deines iPhones anlegt, kann grundsätzlich auf App-Daten zugreifen. Empfehlungen:

- einen starken Gerätecode verwenden,
- Finder-Backups des iPhones verschlüsseln („Lokales Backup verschlüsseln“),
- exportierte JSON-Backups wie vertrauliche Dokumente behandeln (sie sind **nicht** verschlüsselt).

## Berechtigungen

| Berechtigung | Zweck | Text im System-Dialog |
|---|---|---|
| Mitteilungen | Rituale, Reviews, Fristen | Abfrage erst nach Erklärung im Onboarding bzw. in den Einstellungen |
| Face ID | App- und Finanzsperre | „PÓTHOS nutzt Face ID, um deine persönlichen Daten und Finanzen vor fremden Blicken zu schützen.“ |
| Kamera | ISBN-Barcode-Scan | „… ausschließlich, um ISBN-Barcodes von Büchern zu scannen.“ |
| Health (optional) | Trainings, Gewicht, Schlaf lesen | „… es werden keine Daten geschrieben oder weitergegeben.“ |

Die App funktioniert vollständig auch ohne jede dieser Berechtigungen.

## Datenhoheit

- Vollständiger Export jederzeit (JSON, CSV, Markdown, PDF).
- Kontrollierte vollständige Löschung in der App.
- Beispieldaten nur auf Wunsch, getrennt markiert und separat entfernbar.
