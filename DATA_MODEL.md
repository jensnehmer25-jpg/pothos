# Datenmodell

Alle Entitäten sind `Codable`-Wertetypen in `PothosKit/Sources/PothosKit/Models`. Jede Entität hat eine stabile `id: UUID` und wird als JSON-Dokument (`StoredRecord`) gespeichert. Beziehungen sind UUID-Referenzen. Der Schlüssel `kind` ist der stabile Typbezeichner in Datenbank und Backup und wird nie umbenannt.

| kind | Typ | Zweck | Wichtige Felder | Eindeutigkeit |
|---|---|---|---|---|
| `settings` | AppSettings | Einstellungen | Sprache, Darstellung, Benachrichtigungen je Art, Gewichtungen, Sperre, Leseziel, FI-Annahmen, Beispieldaten-IDs | Singleton |
| `profile` | UserProfile | Profil | Name, Geburtsdatum, Position, Leitmotiv, Karriere-Antworten, Onboarding-Status | Singleton |
| `identitySnapshot` | IdentitySnapshot | Identitätsfragen (versioniert) | answers[key], createdAt, day, note | eine Fassung pro Tag |
| `personalValue` | PersonalValue | Werte | name, meaning, rank, isSelected, history | – |
| `manifesto` | Manifesto | Manifest | text, showOnDashboard, versions | Singleton |
| `lifeArea` | LifeArea | Lebensbereiche | key, name, details, symbol, weight 1–5, isArchived | – |
| `horizon` | Horizon | Zeithorizonte | key, name, daysAhead (nil = lebenslang) | – |
| `vision` | VisionEntry | Future Self / Current Self | horizonID (nil = heute), statement, answers, areaVisions, versions | eine je Horizont |
| `goal` | Goal | Ziele | title, details, motivation, lifeAreaID, pillars, horizonID, type, start/targetDay, priority, strategicRelevance, effort, scores, successCriterion, baseline/current/targetValue, unit, manualProgress, status, parentID, dependsOnIDs, risks, obstacles, notes, nextAction, habitIDs, bookIDs, traitIDs, sortIndex, history | – |
| `milestone` | Milestone | Meilensteine | goalID, title, targetDay, isDone, doneDay | – |
| `actionItem` | ActionItem | Aufgaben | title, goalID, knowledgeID, bookID, dueDay, isDone | – |
| `habit` | Habit | Gewohnheiten | name, pillar, lifeAreaID, tracking, direction, target, unit, schedule, startDay, templateKey, targetHistory, reminder, goalIDs, traitIDs | – |
| `habitLog` | HabitLog | Erfassung | habitID, day, value, state (recorded/skipped), note | **je Gewohnheit und Tag** |
| `pausePeriod` | PausePeriod | Pausen | start/endDay, reason, habitIDs (leer = alle) | – |
| `dailyPlan` | DailyPlan | Tagesplan | day, mission, priorities[3], note | **je Tag** |
| `morningCheckIn` | MorningCheckIn | Morgenritual | day, mode, mood, energy, traitID, answers | **je Tag** |
| `eveningCheckIn` | EveningCheckIn | Abendreflexion | day, mode, goalsAchieved, promisesKept, ratings[dimension], answers | **je Tag** |
| `trait` | CharacterTrait | Charakterdimension | key, name, pillar, definition, whyImportant, desiredDevelopment, targetScore, practices, indicators, experiences, habitIDs, goalIDs | – |
| `traitAssessment` | TraitAssessment | Selbsteinschätzung | traitID, day, score 1–10, note | **je Eigenschaft und Tag** |
| `challenge` | Challenge | Herausforderung | category, title, traitKeys, isCustom | – |
| `challengeLog` | ChallengeLog | Verlauf | challengeID, day, status, reflection | **je Herausforderung und Tag** |
| `book` | Book | Bücher | title, author, cover, isbn, year, category, language, format, pageCount, currentPage, audio-Minuten, status, priority, rating, pillars, traitIDs, goalIDs, summary, insights, notes, actionSteps, criticalNote, start/finish/rereadDay, reflection | – |
| `bookNote` | BookNote | Notiz/Zitat | bookID, kind, text, page, knowledgeID | – |
| `readingSession` | ReadingSession | Lesesession | bookID, day, pagesRead, endPosition, minutes, note, insight | – |
| `knowledge` | KnowledgeEntry | Wissen | kind, title, body, source, tags, bookID, goalIDs, traitIDs, lifeAreaIDs, linkedEntryIDs, derivedIDs, reviewInterval, next/lastReviewDay, isFavorite | – |
| `journal` | JournalEntry | Journal | kind, title, body, day, tags, isFavorite, goalIDs, bookIDs, imageFiles | – |
| `review` | Review | Reviews | kind, periodStart/End, answers, priorities, stats (Snapshot), completedAt | **je Art und Periode** |
| `decision` | StrategicDecision | Entscheidungen | title, day, status, answers (16 Felder + 5 Modelle), options (pros/cons/scores), criteria (Gewicht), chosenOptionID, probability, reversibility, reviewDay, review (Ergebnis, Prozess- vs. Ergebnisqualität, Lehren, Denkfehler) | – |
| `achievement` | Achievement | Erfolge | title, category, day, details, impact, evidence, lifeAreaID, competencyIDs | – |
| `competency` | Competency | Kompetenzmatrix | name, category, current/targetLevel 0–5, evidence, measures, literature, applications, bookIDs, history | – |
| `credential` | Credential | Zertifikate/Weiterbildung | title, kind, state, provider, day | – |
| `financialGoal` | FinancialGoal | Finanzziele | kind, target/current/monthly, targetDay | – |
| `financialSnapshot` | FinancialSnapshot | Vermögensstand | day, cash, investments, otherAssets, liabilities, monthlyExpenses | – |
| `workout` | Workout | Training | day, kind, minutes, distanceKm, intensity, source, externalID (HealthKit) | – |
| `bodyLog` | BodyLog | Körperwerte | day, weightKg, sleepHours, recovery, energy | – |
| `programme` | TransformationProgramme | 90-Tage-Programm | startDay, status, pauseStartDay, pausedDays, completedTaskKeys, weeklyNotes, finalReflection | – |
| `reminder` | Reminder | Eigene Erinnerungen | title, body, hour, minute, repeatRule, day | – |

Einige im Auftrag genannte Entitäten sind zusammengefasst:
- `PhilosophicalPillar` ist ein Enum (`Pillar`) und keine Tabelle.
- `HabitSchedule` steckt in `Habit.schedule` (Historie in `targetHistory`).
- `DailyMission` steckt in `DailyPlan.mission`.
- `DecisionOption` und `DecisionReview` sind eingebettet in `StrategicDecision`.
- `LifeVision` heißt `VisionEntry`, `PersonalManifesto` heißt `Manifesto`, `Task` heißt `ActionItem` (Namenskonflikt mit Swift `Task`).

## Eindeutigkeit und Duplikate

- Die Domänenoperationen des Stores aktualisieren bestehende Einträge, statt neue anzulegen (z. B. `setHabitValue`, `saveMorningCheckIn`, `saveReview`).
- Beim Laden entfernt `removeDuplicates()` zusätzlich Duplikate nach obigen Regeln. Es gewinnt jeweils die neueste Version. Getestet.

## Löschregeln (Kaskaden)

| Gelöscht | Wirkung |
|---|---|
| Ziel | Meilensteine gelöscht; Unterziele → übergeordnetes Ziel des gelöschten Ziels; Verweise in `dependsOnIDs` entfernt; Aufgaben behalten, `goalID` = nil |
| Gewohnheit | alle `habitLog`-Einträge gelöscht (Alternative: archivieren) |
| Buch | Notizen und Lesesessions gelöscht |
| Sonstiges | nur der Datensatz |

Jedes Löschen ist **rückgängig machbar** (Toast „Rückgängig“, ca. 6 Sekunden) und wird mit den kaskadierten Datensätzen wiederhergestellt.

## Archivierung

Ziele: Status *Abgeschlossen* / *Verworfen* (Archiv). Gewohnheiten, Lebensbereiche, Horizonte und Herausforderungen: `isArchived`. Archivierte Daten bleiben in Statistik und Historie erhalten.

## Historie

- Ziele: `history` (Titel, Status, Priorität, Zieldatum, Werte, Fortschritt, nächster Schritt, Erfolgskriterium, Elternziel).
- Gewohnheiten: `targetHistory` (Ziel und Rhythmus ab Datum).
- Identität: eine Fassung pro Tag, vollständiger Verlauf.
- Manifest und Vision: frühere Fassungen.
- Werte: Änderungen von Bedeutung und Auswahl.
- Kompetenzen: Niveau je Datum.

## Schema-Versionierung

- `PothosSchema.currentVersion` (aktuell 1) steht in jedem Datensatz und jedem Backup.
- `SchemaMigrator.steps[n]` migriert JSON von Version *n* nach *n + 1*. Das gilt für die lokale Datenbank (beim Laden) und für Backups (beim Import).
- Datensätze mit **höherer** Version als die App werden nicht verändert und bleiben erhalten (Schutz bei Downgrade).
