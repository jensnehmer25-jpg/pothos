import Foundation

public enum AnalyticsRange: Hashable, Sendable, Identifiable {
    case today, week, month, quarter, year, last30, last90, last365, all
    case custom(LocalDay, LocalDay)

    public var id: String { label }

    public static var presets: [AnalyticsRange] { [.today, .week, .month, .quarter, .year, .last30, .last90, .last365, .all] }

    public var label: String {
        let lang = AppLanguage.current
        switch self {
        case .today: return L("Heute", "Today")(lang)
        case .week: return L("Diese Woche", "This week")(lang)
        case .month: return L("Dieser Monat", "This month")(lang)
        case .quarter: return L("Dieses Quartal", "This quarter")(lang)
        case .year: return L("Dieses Jahr", "This year")(lang)
        case .last30: return L("Letzte 30 Tage", "Last 30 days")(lang)
        case .last90: return L("Letzte 90 Tage", "Last 90 days")(lang)
        case .last365: return L("Letzte 365 Tage", "Last 365 days")(lang)
        case .all: return L("Gesamter Zeitraum", "All time")(lang)
        case .custom(let a, let b): return "\(a.string) – \(b.string)"
        }
    }

    public func range(today: LocalDay, earliest: LocalDay?, firstWeekday: Int = 1) -> DayRange {
        switch self {
        case .today: return DayRange(start: today, end: today)
        case .week: return .week(containing: today, firstWeekday: firstWeekday)
        case .month: return .month(containing: today)
        case .quarter: return .quarter(containing: today)
        case .year: return .year(containing: today)
        case .last30: return .last(30, endingOn: today)
        case .last90: return .last(90, endingOn: today)
        case .last365: return .last(365, endingOn: today)
        case .all: return DayRange(start: min(earliest ?? today, today), end: today)
        case .custom(let a, let b): return DayRange(start: a, end: b)
        }
    }
}

/// A transparent score component: value = numerator / denominator.
public struct ScoreComponent: Identifiable, Hashable, Sendable {
    public var id: String { key }
    public let key: String
    public let label: String
    public let explanation: String
    public let numerator: Double
    public let denominator: Double
    public var weight: Double = 1

    /// nil = no data / not applicable (never counted as failure).
    public var value: Double? { denominator > 0 ? (numerator / denominator).clamped(0, 1) : nil }
}

public struct CompositeScore: Hashable, Sendable {
    public let title: String
    public let explanation: String
    public let components: [ScoreComponent]
    public let range: DayRange

    /// Weighted mean of available components (0…100); nil if no data.
    public var value: Double? {
        let available = components.filter { $0.value != nil && $0.weight > 0 }
        let totalWeight = available.reduce(0) { $0 + $1.weight }
        guard totalWeight > 0 else { return nil }
        return available.reduce(0) { $0 + ($1.value ?? 0) * $1.weight } / totalWeight * 100
    }
}

public struct ChartPoint: Identifiable, Hashable, Sendable {
    public var id: String { "\(series)|\(day.string)" }
    public let day: LocalDay
    public let value: Double
    public let series: String
    public init(day: LocalDay, value: Double, series: String = "") {
        self.day = day
        self.value = value
        self.series = series
    }
}

public struct CategoryCount: Identifiable, Hashable, Sendable {
    public var id: String { name }
    public let name: String
    public let count: Int
}

/// Transparent, data-only analytics. Scores measure documented activity –
/// never a person's worth or actual character.
@MainActor
public enum AnalyticsEngine {

    public static func earliestDay(_ store: PothosStore) -> LocalDay? {
        let candidates: [LocalDay?] = [
            store.habitLogs.items.map(\.day).min(),
            store.mornings.items.map(\.day).min(),
            store.evenings.items.map(\.day).min(),
            store.readingSessions.items.map(\.day).min(),
            store.journal.items.map(\.day).min(),
            store.goals.items.map { LocalDay($0.createdAt, calendar: store.calendar) }.min()
        ]
        return candidates.compactMap { $0 }.min()
    }

    // MARK: Components

    static func t(_ de: String, _ en: String) -> String { L(de, en).text }

    public static func habitComponent(_ store: PothosStore, range: DayRange, pillar: Pillar?) -> ScoreComponent {
        let habits = store.habits.items.filter { !$0.isArchived && (pillar == nil || $0.pillar == pillar) }
        let r = HabitEngine.overallRate(habits: habits, range: range, today: store.today, logIndex: store.habitLogIndex,
                                        pauses: store.pauses.items, firstWeekday: store.settings.firstWeekday)
        return ScoreComponent(key: "habits.\(pillar?.rawValue ?? "all")",
                              label: pillar == nil ? t("Gewohnheiten", "Habits") : t("Gewohnheiten der Säule", "Pillar habits"),
                              explanation: t("Erfüllte fällige Einheiten / fällige Einheiten. Pausen, nicht fällige und bewusst ausgelassene Tage zählen nicht.",
                                             "Completed due units / due units. Pauses, non-due and consciously skipped days do not count."),
                              numerator: Double(r.completed), denominator: Double(r.due))
    }

    public static func goalMaintenance(_ store: PothosStore, range: DayRange) -> ScoreComponent {
        let open = store.goals.items.filter { $0.status.isOpen }
        let cal = store.calendar
        let touched = open.filter { g in
            let dates = [g.updatedAt, g.lastReviewedAt].compactMap { $0 } + g.history.map(\.date)
            return dates.contains { range.contains(LocalDay($0, calendar: cal)) }
        }
        return ScoreComponent(key: "goals.maintenance", label: t("Zielpflege", "Goal maintenance"),
                              explanation: t("Aktive Ziele, die im Zeitraum aktualisiert oder überprüft wurden / aktive Ziele.",
                                             "Active goals updated or reviewed in the period / active goals."),
                              numerator: Double(touched.count), denominator: Double(open.count))
    }

    public static func milestoneComponent(_ store: PothosStore, range: DayRange) -> ScoreComponent {
        let today = store.today
        let due = store.milestones.items.filter { m in
            guard let t = m.targetDay else { return false }
            return range.contains(t) && t <= today
        }
        return ScoreComponent(key: "goals.milestones", label: t("Fällige Meilensteine erreicht", "Due milestones reached"),
                              explanation: t("Erreichte Meilensteine mit Zieldatum im Zeitraum / fällige Meilensteine.",
                                             "Reached milestones due in the period / due milestones."),
                              numerator: Double(due.filter(\.isDone).count), denominator: Double(due.count))
    }

    public static func challengeComponent(_ store: PothosStore, range: DayRange, pillar: Pillar?) -> ScoreComponent {
        let logs = store.challengeLogs.items.filter { log in
            guard range.contains(log.day), log.status != .declined else { return false }
            guard let pillar else { return true }
            return store.challenges.item(log.challengeID)?.category.pillar == pillar
        }
        return ScoreComponent(key: "challenges.\(pillar?.rawValue ?? "all")", label: t("Charakter-Herausforderungen", "Character challenges"),
                              explanation: t("Gemeisterte / angenommene Herausforderungen im Zeitraum. Abgelehnte zählen nicht.",
                                             "Completed / accepted challenges in the period. Declined ones do not count."),
                              numerator: Double(logs.filter { $0.status == .completed }.count), denominator: Double(logs.count))
    }

    private static func elapsedDays(_ range: DayRange, today: LocalDay) -> [LocalDay] {
        range.days.filter { $0 <= today }
    }

    public static func readingComponent(_ store: PothosStore, range: DayRange) -> ScoreComponent {
        let days = elapsedDays(range, today: store.today)
        let readDays = Set(store.readingSessions.items.filter { range.contains($0.day) }.map(\.day))
        return ScoreComponent(key: "education.reading", label: t("Lesekontinuität", "Reading consistency"),
                              explanation: t("Tage mit Lesesession / Tage im Zeitraum (bis heute).",
                                             "Days with a reading session / days in the period (until today)."),
                              numerator: Double(readDays.count), denominator: Double(days.count))
    }

    public static func knowledgeComponent(_ store: PothosStore, range: DayRange) -> ScoreComponent {
        let weeks = range.weeks(firstWeekday: store.settings.firstWeekday).filter { $0.start <= store.today }
        let created = store.knowledge.items.map { LocalDay($0.createdAt, calendar: store.calendar) }
        let active = weeks.filter { w in created.contains { w.contains($0) } }
        return ScoreComponent(key: "education.knowledge", label: t("Dokumentierte Erkenntnisse", "Documented insights"),
                              explanation: t("Wochen mit mindestens einer neuen Erkenntnis / Wochen im Zeitraum.",
                                             "Weeks with at least one new insight / weeks in the period."),
                              numerator: Double(active.count), denominator: Double(weeks.count))
    }

    public static func checkInComponent(_ store: PothosStore, range: DayRange) -> ScoreComponent {
        let days = elapsedDays(range, today: store.today)
        let mornings = store.mornings.items.filter { range.contains($0.day) }.count
        let evenings = store.evenings.items.filter { range.contains($0.day) && $0.day <= store.today }.count
        // Today's evening is not yet due before it happened.
        let expected = days.count * 2 - (days.contains(store.today) && store.evening(for: store.today) == nil ? 1 : 0)
        return ScoreComponent(key: "reflection.checkins", label: t("Morgen- und Abend-Check-ins", "Morning and evening check-ins"),
                              explanation: t("Durchgeführte Check-ins / mögliche Check-ins im Zeitraum.",
                                             "Completed check-ins / possible check-ins in the period."),
                              numerator: Double(mornings + evenings), denominator: Double(max(0, expected)))
    }

    public static func weeklyReviewComponent(_ store: PothosStore, range: DayRange) -> ScoreComponent {
        let fw = store.settings.firstWeekday
        let completedWeeks = range.weeks(firstWeekday: fw).filter { $0.end < store.today }
            .map { DayRange.week(containing: $0.start, firstWeekday: fw) }
        let unique = Array(Set(completedWeeks))
        let done = unique.filter { w in store.reviews.items.contains { $0.kind == .weekly && $0.periodStart == w.start && $0.completedAt != nil } }
        return ScoreComponent(key: "reflection.weekly", label: t("Wochenreviews", "Weekly reviews"),
                              explanation: t("Abgeschlossene Wochenreviews / abgeschlossene Wochen im Zeitraum.",
                                             "Completed weekly reviews / completed weeks in the period."),
                              numerator: Double(done.count), denominator: Double(unique.count))
    }

    public static func decisionReviewComponent(_ store: PothosStore, range: DayRange) -> ScoreComponent {
        let due = store.decisions.items.filter { d in
            guard let r = d.reviewDay else { return false }
            return range.contains(r) && r <= store.today
        }
        return ScoreComponent(key: "strategy.decisions", label: t("Entscheidungs-Reviews", "Decision reviews"),
                              explanation: t("Fällige Entscheidungen, deren Ergebnis überprüft wurde / fällige Entscheidungen.",
                                             "Due decisions whose outcome was reviewed / due decisions."),
                              numerator: Double(due.filter { $0.review != nil }.count), denominator: Double(due.count))
    }

    // MARK: Scores

    public static func pillarScore(_ pillar: Pillar, store: PothosStore, range: DayRange) -> CompositeScore {
        var components = [habitComponent(store, range: range, pillar: pillar)]
        switch pillar {
        case .alexander:
            components += [goalMaintenance(store, range: range), milestoneComponent(store, range: range), challengeComponent(store, range: range, pillar: .alexander)]
        case .aristotle:
            components += [readingComponent(store, range: range), knowledgeComponent(store, range: range), challengeComponent(store, range: range, pillar: .aristotle)]
        case .aurelius:
            components += [checkInComponent(store, range: range), challengeComponent(store, range: range, pillar: .aurelius)]
        case .machiavelli:
            components += [challengeComponent(store, range: range, pillar: .machiavelli), decisionReviewComponent(store, range: range), weeklyReviewComponent(store, range: range)]
        }
        let explanation = t("Mittelwert der verfügbaren Komponenten. Komponenten ohne Daten werden nicht gewertet.",
                            "Mean of the available components. Components without data are not counted.")
        return CompositeScore(title: "\(pillar.label) Score", explanation: explanation, components: components, range: range)
    }

    /// PÓTHOS Activity Index – documented activity only.
    public static func activityIndex(store: PothosStore, range: DayRange) -> CompositeScore {
        let w = store.settings.activityWeights
        func mean(_ parts: [ScoreComponent], key: String, label: String, explanation: String, weight: Double) -> ScoreComponent {
            let available = parts.compactMap(\.value)
            let value = available.isEmpty ? 0 : available.reduce(0, +) / Double(available.count)
            return ScoreComponent(key: key, label: label, explanation: explanation,
                                  numerator: available.isEmpty ? 0 : value, denominator: available.isEmpty ? 0 : 1, weight: weight)
        }
        let habits = habitComponent(store, range: range, pillar: nil)
        var habitWeighted = habits
        habitWeighted.weight = w.habits
        let goals = mean([goalMaintenance(store, range: range), milestoneComponent(store, range: range)], key: "goals",
                         label: t("Strategische Ziele", "Strategic goals"),
                         explanation: t("Mittel aus Zielpflege und erreichten fälligen Meilensteinen.", "Mean of goal maintenance and reached due milestones."),
                         weight: w.goals)
        let education = mean([readingComponent(store, range: range), knowledgeComponent(store, range: range)], key: "education",
                             label: t("Bildung", "Education"),
                             explanation: t("Mittel aus Lesekontinuität und Wochen mit dokumentierten Erkenntnissen.", "Mean of reading consistency and weeks with documented insights."),
                             weight: w.education)
        let reflection = mean([checkInComponent(store, range: range), weeklyReviewComponent(store, range: range)], key: "reflection",
                              label: t("Reflexion", "Reflection"),
                              explanation: t("Mittel aus Check-in-Regelmäßigkeit und Wochenreviews.", "Mean of check-in regularity and weekly reviews."),
                              weight: w.reflection)
        var character = challengeComponent(store, range: range, pillar: nil)
        character.weight = w.character
        return CompositeScore(title: "PÓTHOS Activity Index",
                              explanation: t("Gewichteter Mittelwert dokumentierter Aktivitäten. Misst weder deinen Wert noch deine Persönlichkeit. Bereiche ohne Daten werden ausgelassen und die Gewichte neu verteilt.",
                                             "Weighted mean of documented activities. Measures neither your worth nor your personality. Areas without data are skipped and weights redistributed."),
                              components: [habitWeighted, goals, education, reflection, character], range: range)
    }

    // MARK: Series

    public static func energySeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        var points = store.mornings.items.filter { range.contains($0.day) }.compactMap { m in
            m.energy.map { ChartPoint(day: m.day, value: Double($0), series: t("Morgen", "Morning")) }
        }
        points += store.evenings.items.filter { range.contains($0.day) }.compactMap { e in
            e.rating(.energy).map { ChartPoint(day: e.day, value: Double($0), series: t("Abend", "Evening")) }
        }
        return points.sorted { $0.day < $1.day }
    }

    public static func ratingSeries(_ store: PothosStore, range: DayRange, dimensions: [RatingDimension]) -> [ChartPoint] {
        store.evenings.items.filter { range.contains($0.day) }.flatMap { e in
            dimensions.compactMap { d in e.rating(d).map { ChartPoint(day: e.day, value: Double($0), series: d.label) } }
        }.sorted { $0.day < $1.day }
    }

    /// Bucket helper: weeks for ranges ≤ 120 days, months otherwise.
    public static func buckets(_ range: DayRange, firstWeekday: Int) -> [DayRange] {
        range.count <= 120 ? range.weeks(firstWeekday: firstWeekday) : range.months()
    }

    public static func habitRateSeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        let fw = store.settings.firstWeekday
        let habits = store.habits.items.filter { !$0.isArchived }
        return buckets(range, firstWeekday: fw).filter { $0.start <= store.today }.compactMap { b in
            let r = HabitEngine.overallRate(habits: habits, range: b, today: store.today, logIndex: store.habitLogIndex, pauses: store.pauses.items, firstWeekday: fw)
            return r.rate.map { ChartPoint(day: b.start, value: $0 * 100, series: t("Erfüllung", "Completion")) }
        }
    }

    public static func readingMinutesSeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        let sessions = store.readingSessions.items
        return buckets(range, firstWeekday: store.settings.firstWeekday).map { b in
            ChartPoint(day: b.start, value: Double(sessions.filter { b.contains($0.day) }.reduce(0) { $0 + $1.minutes }), series: t("Lesezeit", "Reading time"))
        }
    }

    public static func deepWorkSeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        let ids = Set(store.habits.items.filter { $0.templateKey == "deepWork" || ($0.tracking == .duration && $0.name.localizedCaseInsensitiveContains("deep work")) }.map(\.id))
        let logs = store.habitLogs.items.filter { ids.contains($0.habitID) && $0.state == .recorded }
        return buckets(range, firstWeekday: store.settings.firstWeekday).map { b in
            ChartPoint(day: b.start, value: logs.filter { b.contains($0.day) }.reduce(0) { $0 + $1.value }, series: "Deep Work")
        }
    }

    public static func workoutSeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        buckets(range, firstWeekday: store.settings.firstWeekday).map { b in
            ChartPoint(day: b.start, value: Double(store.workouts.items.filter { b.contains($0.day) }.count), series: t("Trainings", "Workouts"))
        }
    }

    public static func knowledgeSeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        let days = store.knowledge.items.map { LocalDay($0.createdAt, calendar: store.calendar) }
        return buckets(range, firstWeekday: store.settings.firstWeekday).map { b in
            ChartPoint(day: b.start, value: Double(days.filter { b.contains($0) }.count), series: t("Erkenntnisse", "Insights"))
        }
    }

    public static func milestoneSeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        let days = store.milestones.items.compactMap(\.doneDay)
        return buckets(range, firstWeekday: store.settings.firstWeekday).map { b in
            ChartPoint(day: b.start, value: Double(days.filter { b.contains($0) }.count), series: t("Meilensteine", "Milestones"))
        }
    }

    public static func reflectionSeries(_ store: PothosStore, range: DayRange) -> [ChartPoint] {
        buckets(range, firstWeekday: store.settings.firstWeekday).map { b in
            let n = store.mornings.items.filter { b.contains($0.day) }.count + store.evenings.items.filter { b.contains($0.day) }.count
            return ChartPoint(day: b.start, value: Double(n), series: t("Check-ins", "Check-ins"))
        }
    }

    public static func goalProgressSeries(_ store: PothosStore) -> [CategoryCount] {
        store.goals.items.filter { $0.status.isOpen }.map { CategoryCount(name: $0.title, count: Int((store.progress(of: $0) * 100).rounded())) }
    }

    /// Activities (completed habit units, reading sessions, goals, journal) per life area.
    public static func distributionByArea(_ store: PothosStore, range: DayRange) -> [CategoryCount] {
        var counts: [UUID: Int] = [:]
        let habitArea = Dictionary(store.habits.items.compactMap { h in h.lifeAreaID.map { (h.id, $0) } }, uniquingKeysWith: { a, _ in a })
        for log in store.habitLogs.items where range.contains(log.day) && log.state == .recorded {
            if let area = habitArea[log.habitID] { counts[area, default: 0] += 1 }
        }
        for goal in store.goals.items where !goal.status.isClosed {
            if let area = goal.lifeAreaID { counts[area, default: 0] += 1 }
        }
        for a in store.achievements.items where range.contains(a.day) {
            if let area = a.lifeAreaID { counts[area, default: 0] += 1 }
        }
        return store.activeLifeAreas.map { CategoryCount(name: $0.name, count: counts[$0.id] ?? 0) }
    }

    /// Completed habit units + linked activities per pillar.
    public static func distributionByPillar(_ store: PothosStore, range: DayRange) -> [CategoryCount] {
        var counts: [Pillar: Int] = [:]
        let habitPillar = Dictionary(store.habits.items.map { ($0.id, $0.pillar) }, uniquingKeysWith: { a, _ in a })
        for log in store.habitLogs.items where range.contains(log.day) {
            guard let h = store.habits.item(log.habitID), HabitEngine.isCompleted(h, log: log), let p = habitPillar[log.habitID] else { continue }
            counts[p, default: 0] += 1
        }
        for s in store.readingSessions.items where range.contains(s.day) {
            let pillars = store.books.item(s.bookID)?.pillars ?? []
            for p in (pillars.isEmpty ? [.aristotle] : pillars) { counts[p, default: 0] += 1 }
        }
        for log in store.challengeLogs.items where range.contains(log.day) && log.status == .completed {
            if let c = store.challenges.item(log.challengeID) { counts[c.category.pillar, default: 0] += 1 }
        }
        for d in store.decisions.items where range.contains(d.day) { counts[.machiavelli, default: 0] += 1 }
        return Pillar.allCases.map { CategoryCount(name: $0.label, count: counts[$0] ?? 0) }
    }
}
