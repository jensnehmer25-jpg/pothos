# Roadmap

Legende: ✅ umgesetzt · 🟡 vorbereitet / teilweise · ⬜ offen

## Phase 1 – Functional Foundation
| Funktion | Status |
|---|---|
| Xcode-Projekt + reproduzierbarer Generator (XcodeGen) | ✅ |
| Design System (Dark/Light, Serifen-Typografie, Komponenten) | ✅ |
| Navigation (5 Tabs, Deep Links, Sheets) | ✅ |
| SwiftData-Datenhaltung (versioniert) | ✅ |
| Onboarding „Define Your Destiny“ | ✅ |
| Today Dashboard | ✅ |
| Morgen-/Abend-Check-in | ✅ |
| Habit Tracker | ✅ |
| Lebensvision | ✅ |
| Zielmanagement | ✅ |
| Bibliothek & Lesefortschritt | ✅ |
| Lokale Benachrichtigungen | ✅ |
| Einstellungen | ✅ |
| JSON-Backup & Wiederherstellung | ✅ |

## Phase 2 – Strategic Development
| Funktion | Status |
|---|---|
| Zielhierarchien, Abhängigkeiten, Rückwärtsplanung | ✅ |
| Strategische Roadmap (Hierarchie + Gantt) | ✅ |
| Character Development, Challenges, Radar | ✅ |
| Knowledge Management (Volltext, Tags, Wiederholung) | ✅ |
| Entscheidungsjournal (Matrix, Modelle, Review) | ✅ |
| Karriereentwicklung (Kompetenzmatrix, Erfolge) | ✅ |
| Analytics (Scores, Zeiträume, Diagramme) | ✅ |
| Weekly & Monthly Review | ✅ |

## Phase 3 – Personal Operating System
| Funktion | Status |
|---|---|
| Quartals- und Jahresreview, Jahresbericht (PDF/Markdown) | ✅ |
| 90-Tage-Programm | ✅ |
| Financial Independence (Szenarien, FI) | ✅ |
| Physical Development | ✅ |
| Regelbasierter Mentor | ✅ |
| Face-ID-Sperre, Sichtschutz, Finanzschutz | ✅ |
| Erweiterte Backups (automatisch, vor Import/Löschen, CSV/Markdown) | ✅ |

## Phase 4 – Apple Ecosystem
| Funktion | Status |
|---|---|
| Home-/Lock-Screen-Widgets | 🟡 implementiert als optionales Target (App Groups nötig) |
| Apple Health (lesen) | 🟡 implementiert, Capability optional |
| App Intents / Kurzbefehle / Siri | ⬜ Deep-Link-Struktur vorbereitet |
| Apple Watch | ⬜ |
| iCloud-Synchronisation | 🟡 Merge-Logik und Record-Modell vorbereitet |
| Optionale KI-Unterstützung | ⬜ `MentorInsight` als Schnittstelle; nur On-Device oder mit ausdrücklicher Zustimmung und Keychain-Schlüssel |

## Nächste sinnvolle Schritte
1. Erster Build und Feinschliff auf dem iPhone 17 Pro (TESTING.md › Prüfliste).
2. URL-Schema `pothos://` registrieren und App Intents für „Morgen-Check-in starten“, „Gewohnheit abhaken“ und „Lesesession erfassen“.
3. Englische Übersetzung vervollständigen (Xcode › String Catalog).
4. iCloud-Sync über CloudKit (Schema V2 ohne Unique-Constraint, Konfliktauflösung per `updatedAt`).
5. Interaktive Widgets (Gewohnheit direkt im Widget abhaken, iOS 17+ App Intents).
