import Foundation

/// Creates the editable initial configuration. All operations are idempotent.
@MainActor
public enum Seeder {

    /// Base configuration on first launch: settings, profile context, life
    /// areas, horizons, value catalogue, traits, challenges, competencies.
    /// Habits and books are optional (offered in onboarding).
    public static func seedBaseConfiguration(_ store: PothosStore, language: AppLanguage = .de) {
        let lang = language
        if store.appSettings.items.isEmpty {
            var s = AppSettings()
            s.language = lang
            for kind in NotificationKind.allCases { s.setNotification(kind, kind.defaultSetting) }
            store.save(s)
        }
        if store.profiles.items.isEmpty {
            var p = UserProfile()
            p.createdAt = store.now()
            p.updatedAt = store.now()
            p.currentPosition = L("IT Portfolio Manager", "IT Portfolio Manager")(lang)
            p.organization = L("Großes internationales Energieunternehmen", "Large international energy company")(lang)
            p.careerAspiration = L("Strategische Führungsposition", "Strategic leadership position")(lang)
            p.interests = [L("Philosophie", "Philosophy"), L("Geschichte", "History"), L("Wirtschaft", "Economics"),
                           L("Politik", "Politics"), L("Psychologie", "Psychology"), L("Strategie", "Strategy")].map { $0(lang) }
            p.motto = SeedCatalog.motto(lang)
            p.context = L("Beruflich: Strategie, Governance, Priorisierung, Ressourcenmanagement, Finanzen und komplexe Stakeholder-Strukturen. Ziele: strategische Führung, finanzielle Unabhängigkeit, körperliche Leistungsfähigkeit, intellektuelle Entwicklung, bewusstes Leben.",
                          "Professionally: strategy, governance, prioritisation, resource management, finance and complex stakeholder structures. Aims: strategic leadership, financial independence, physical fitness, intellectual development, conscious living.")(lang)
            p.careerAnswers["currentPosition"] = p.currentPosition
            store.save(p)
        }
        if store.lifeAreas.items.isEmpty {
            store.save(SeedCatalog.lifeAreas.enumerated().map { i, seed in
                var a = LifeArea()
                a.key = seed.key
                a.name = seed.name(lang)
                a.details = seed.details(lang)
                a.symbol = seed.symbol
                a.sortIndex = i
                return a
            })
        }
        if store.horizons.items.isEmpty {
            store.save(SeedCatalog.horizons.enumerated().map { i, seed in
                var h = Horizon()
                h.key = seed.key
                h.name = seed.name(lang)
                h.daysAhead = seed.days
                h.sortIndex = i * 10
                return h
            })
        }
        if store.values.items.isEmpty {
            store.save(SeedCatalog.values.map { name in
                var v = PersonalValue()
                v.name = name(lang)
                return v
            })
        }
        if store.traits.items.isEmpty {
            store.save(SeedCatalog.traits.enumerated().map { i, seed in
                var t = CharacterTrait()
                t.key = seed.key
                t.name = seed.name(lang)
                t.pillar = seed.pillar
                t.definition = seed.definition(lang)
                t.practices = seed.practices(lang)
                t.indicators = seed.indicators(lang)
                t.sortIndex = i
                return t
            })
        }
        if store.challenges.items.isEmpty {
            store.save(SeedCatalog.challenges.map { seed in
                var c = Challenge()
                c.key = seed.key
                c.category = seed.category
                c.title = seed.title(lang)
                c.traitKeys = seed.traitKeys
                return c
            })
        }
        if store.competencies.items.isEmpty {
            store.save(SeedCatalog.competencies.enumerated().map { i, seed in
                var c = Competency()
                c.key = seed.key
                c.name = seed.name(lang)
                c.category = seed.category(lang)
                c.sortIndex = i
                return c
            })
        }
        store.flush()
    }

    /// Adds the selected starter habits (skips templates that already exist).
    public static func seedHabits(_ store: PothosStore, keys: Set<String>? = nil, language: AppLanguage = .de) {
        let existing = Set(store.habits.items.compactMap(\.templateKey))
        var order = (store.habits.items.map(\.sortIndex).max() ?? 0)
        for seed in SeedCatalog.habits where !existing.contains(seed.key) && (keys?.contains(seed.key) ?? true) {
            var h = Habit()
            h.name = seed.name(language)
            h.details = seed.details(language)
            h.pillar = seed.pillar
            h.tracking = seed.tracking
            h.target = seed.target
            h.unit = seed.unit(language)
            h.schedule = seed.schedule
            h.templateKey = seed.key
            h.startDay = store.today
            h.lifeAreaID = seed.areaKey.flatMap { key in store.lifeAreas.items.first { $0.key == key }?.id }
            order += 1
            h.sortIndex = order
            store.saveHabit(h)
        }
    }

    /// Adds the curated starter library (skips books that already exist).
    public static func seedBooks(_ store: PothosStore, keys: Set<String>? = nil, language: AppLanguage = .de) {
        let existing = Set(store.books.items.compactMap(\.seedKey))
        for (i, seed) in SeedCatalog.books.enumerated() where !existing.contains(seed.key) && (keys?.contains(seed.key) ?? true) {
            var b = Book()
            b.title = seed.title(language)
            b.author = seed.author
            b.pillars = [seed.pillar]
            b.category = seed.category(language)
            b.criticalNote = seed.criticalNote(language)
            b.status = .wishlist
            b.seedKey = seed.key
            b.sortIndex = i
            store.saveBook(b)
        }
    }

    public static func adoptManifestoDraft(_ store: PothosStore, language: AppLanguage = .de) {
        guard store.manifesto == nil || store.manifesto?.text.isBlank == true else { return }
        store.saveManifesto(text: SeedCatalog.manifestoDraft(language), showOnDashboard: true)
    }

    /// Optional sample data to explore the app. All created IDs are recorded
    /// in the settings so they can be removed separately at any time.
    public static func importSampleData(_ store: PothosStore, language: AppLanguage = .de) {
        let lang = language
        let today = store.today
        var ids: [UUID] = []
        func track<T: PothosEntity>(_ item: T) { ids.append(item.id); store.save(item) }

        let career = store.lifeAreas.items.first { $0.key == "career" }?.id
        let y10 = store.horizon(key: "y10")?.id
        let year = store.horizon(key: "year")?.id
        let quarter = store.horizon(key: "quarter")?.id

        var vision = Goal()
        vision.title = L("[Beispiel] Strategische Führungsverantwortung übernehmen", "[Sample] Take on strategic leadership")(lang)
        vision.type = .vision
        vision.horizonID = y10
        vision.lifeAreaID = career
        vision.pillars = [.alexander, .machiavelli]
        vision.priority = 5
        vision.createdAt = store.now()
        track(vision)

        var yearly = Goal()
        yearly.title = L("[Beispiel] Ein bedeutendes Transformationsvorhaben leiten", "[Sample] Lead a significant transformation initiative")(lang)
        yearly.type = .project
        yearly.horizonID = year
        yearly.lifeAreaID = career
        yearly.parentID = vision.id
        yearly.pillars = [.alexander]
        yearly.priority = 4
        yearly.startDay = today.startOfYear
        yearly.targetDay = today.endOfYear
        yearly.nextAction = L("Stakeholder-Landkarte skizzieren", "Sketch the stakeholder map")(lang)
        yearly.createdAt = store.now()
        track(yearly)

        var q = Goal()
        q.title = L("[Beispiel] Stakeholder-Management entwickeln", "[Sample] Develop stakeholder management")(lang)
        q.type = .learning
        q.horizonID = quarter
        q.lifeAreaID = career
        q.parentID = yearly.id
        q.pillars = [.machiavelli]
        q.targetDay = today.endOfQuarter
        q.manualProgress = 0.3
        q.createdAt = store.now()
        track(q)

        for (i, title) in [L("[Beispiel] Interessen der Kernstakeholder analysiert", "[Sample] Key stakeholder interests analysed"),
                           L("[Beispiel] Lenkungskreis etabliert", "[Sample] Steering committee established")].enumerated() {
            var m = Milestone()
            m.goalID = yearly.id
            m.title = title(lang)
            m.targetDay = today.adding(days: 14 + i * 30)
            m.sortIndex = i
            m.isDone = i == 0
            m.doneDay = i == 0 ? today.adding(days: -3) : nil
            track(m)
        }

        var reading = Goal()
        reading.title = L("[Beispiel] 24 Bücher in diesem Jahr lesen", "[Sample] Read 24 books this year")(lang)
        reading.type = .quantitative
        reading.horizonID = year
        reading.lifeAreaID = store.lifeAreas.items.first { $0.key == "intellect" }?.id
        reading.pillars = [.aristotle]
        reading.baselineValue = 0
        reading.targetValue = 24
        reading.currentValue = 3
        reading.unit = L("Bücher", "books")(lang)
        reading.targetDay = today.endOfYear
        reading.nextAction = L("Heute 30 Minuten lesen", "Read 30 minutes today")(lang)
        reading.createdAt = store.now()
        track(reading)

        for offset in 1...14 {
            let day = today.adding(days: -offset)
            for habit in store.activeHabits where habit.schedule.kind.isDayBased {
                guard StableHash.fnv1a("\(habit.name)\(day.string)") % 10 < 7, HabitEngine.isScheduled(habit, on: day) else { continue }
                var log = HabitLog()
                log.habitID = habit.id
                log.day = day
                log.value = habit.target(on: day)
                if store.habitLog(habitID: habit.id, day: day) == nil { track(log) }
            }
            if store.morning(for: day) == nil && offset % 3 != 0 {
                var m = MorningCheckIn()
                m.day = day
                m.energy = Int(4 + StableHash.fnv1a("e\(day.string)") % 6)
                m.mood = Int(5 + StableHash.fnv1a("m\(day.string)") % 5)
                m.answers["keyAction"] = L("[Beispiel] Wichtigste Aufgabe zuerst", "[Sample] Most important task first")(lang)
                track(m)
            }
        }

        var journal = JournalEntry()
        journal.kind = .philosophical
        journal.title = L("[Beispiel] Über Kontrolle", "[Sample] On control")(lang)
        journal.body = L("Beispieleintrag: Heute habe ich bewusst zwischen dem unterschieden, was ich beeinflussen kann, und dem, was nicht.",
                         "Sample entry: Today I consciously distinguished between what I can influence and what I cannot.")(lang)
        journal.day = today.adding(days: -2)
        track(journal)

        var insight = KnowledgeEntry()
        insight.kind = .mentalModel
        insight.title = L("[Beispiel] Second-Order-Thinking", "[Sample] Second-order thinking")(lang)
        insight.body = L("Frage bei jeder wichtigen Entscheidung: Und was passiert danach?", "For every important decision, ask: and what happens next?")(lang)
        insight.tags = ["Beispiel", "Strategie"]
        insight.createdAt = store.now()
        track(insight)

        // A sample book in progress with a few reading sessions.
        var book = Book()
        book.title = L("[Beispiel] Selbstbetrachtungen", "[Sample] Meditations")(lang)
        book.author = "Marc Aurel"
        book.pillars = [.aurelius]
        book.status = .reading
        book.pageCount = 200
        book.currentPage = 64
        book.startDay = today.adding(days: -10)
        track(book)
        for (i, pages) in [22, 18, 24].enumerated() {
            var session = ReadingSession()
            session.bookID = book.id
            session.day = today.adding(days: -9 + i * 4)
            session.pagesRead = pages
            session.minutes = 25 + i * 5
            track(session)
        }

        // Subjective self-assessments (baseline 30 days ago and today) for the radar.
        for trait in store.traits.items.filter(\.isActive) {
            let h = StableHash.fnv1a(trait.name)
            var baseline = TraitAssessment()
            baseline.traitID = trait.id
            baseline.day = today.adding(days: -30)
            baseline.score = Int(3 + h % 4)
            track(baseline)
            var current = TraitAssessment()
            current.traitID = trait.id
            current.day = today
            current.score = min(10, baseline.score + Int(h % 3))
            track(current)
        }

        for (offset, kind) in [(1, WorkoutKind.strength), (3, .running), (5, .strength)] {
            var w = Workout()
            w.day = today.adding(days: -offset)
            w.kind = kind
            w.minutes = kind == .running ? 35 : 50
            w.distanceKm = kind == .running ? 6.2 : nil
            track(w)
        }

        store.updateSettings { $0.sampleRecordIDs.append(contentsOf: ids) }
        store.flush()
    }
}
