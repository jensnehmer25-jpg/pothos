import Foundation

public struct ReviewStat: Identifiable, Hashable, Sendable {
    public var id: String { key }
    public let key: String
    public let label: String
    public let value: String
}

/// Review periods, due logic and aggregated statistics.
@MainActor
public enum ReviewEngine {
    private static func t(_ de: String, _ en: String) -> String { L(de, en).text }

    public static func period(_ kind: ReviewKind, containing day: LocalDay, firstWeekday: Int = 1) -> DayRange {
        switch kind {
        case .weekly: return .week(containing: day, firstWeekday: firstWeekday)
        case .monthly: return .month(containing: day)
        case .quarterly: return .quarter(containing: day)
        case .annual: return .year(containing: day)
        }
    }

    /// The period a review started today should cover: the running period
    /// near its end, otherwise the previous one if it has not been reviewed.
    public static func suggestedPeriod(_ kind: ReviewKind, store: PothosStore) -> DayRange {
        let today = store.today
        let fw = store.settings.firstWeekday
        let current = period(kind, containing: today, firstWeekday: fw)
        let previous = period(kind, containing: current.start.adding(days: -1), firstWeekday: fw)
        let daysLeft = today.days(until: current.end)
        let nearEnd: Bool
        switch kind {
        case .weekly: nearEnd = daysLeft <= 2
        case .monthly: nearEnd = daysLeft <= 4
        case .quarterly: nearEnd = daysLeft <= 10
        case .annual: nearEnd = daysLeft <= 20
        }
        if nearEnd { return current }
        let prevDone = store.review(kind: kind, periodStart: previous.start)?.completedAt != nil
        // Never ask to review a period that ended before PÓTHOS was used.
        if prevDone || previous.end < firstUseDay(store) { return current }
        return previous
    }

    /// First day of use: profile creation or the earliest recorded data.
    public static func firstUseDay(_ store: PothosStore) -> LocalDay {
        let created = LocalDay(store.profile.createdAt, calendar: store.calendar)
        return min(created, AnalyticsEngine.earliestDay(store) ?? created)
    }

    public static func isDue(_ kind: ReviewKind, store: PothosStore) -> Bool {
        let p = suggestedPeriod(kind, store: store)
        guard store.review(kind: kind, periodStart: p.start)?.completedAt == nil else { return false }
        let today = store.today
        return p.end < today || today.days(until: p.end) <= (kind == .weekly ? 1 : 3)
    }

    public static func title(_ kind: ReviewKind, period: DayRange) -> String {
        switch kind {
        case .weekly:
            let w = period.start.isoWeek
            return t("KW \(w.week) / \(w.year)", "Week \(w.week) / \(w.year)")
        case .monthly:
            let f = DateFormatter()
            f.locale = AppLanguage.current.locale
            f.dateFormat = "LLLL yyyy"
            return f.string(from: period.start.noon())
        case .quarterly: return "Q\(period.start.quarter) \(period.start.year)"
        case .annual: return "\(period.start.year)"
        }
    }

    /// Aggregated statistics for a period (shown in reviews, stored as snapshot).
    public static func stats(store: PothosStore, range: DayRange) -> [ReviewStat] {
        let today = store.today
        let fw = store.settings.firstWeekday
        var stats: [ReviewStat] = []
        let habitRate = HabitEngine.overallRate(habits: store.habits.items.filter { !$0.isArchived }, range: range, today: today,
                                                logIndex: store.habitLogIndex, pauses: store.pauses.items, firstWeekday: fw)
        stats.append(.init(key: "habitRate", label: t("Gewohnheiten erfüllt", "Habits completed"),
                           value: habitRate.rate.map { NumberText.percent($0) + " (\(habitRate.completed)/\(habitRate.due))" } ?? "–"))
        let mornings = store.mornings.items.filter { range.contains($0.day) }
        let evenings = store.evenings.items.filter { range.contains($0.day) }
        stats.append(.init(key: "checkins", label: t("Check-ins (Morgen / Abend)", "Check-ins (morning / evening)"), value: "\(mornings.count) / \(evenings.count)"))
        let energies = mornings.compactMap(\.energy)
        if !energies.isEmpty {
            stats.append(.init(key: "energy", label: t("Ø Energie", "Avg energy"),
                               value: NumberText.format(Double(energies.reduce(0, +)) / Double(energies.count), maxFraction: 1) + " / 10"))
        }
        let reading = ReadingEngine.stats(books: store.books.items, sessions: store.readingSessions.items, range: range, today: today)
        stats.append(.init(key: "reading", label: t("Lesen", "Reading"),
                           value: t("\(reading.pagesRead) Seiten · \(reading.minutesRead) Min.", "\(reading.pagesRead) pages · \(reading.minutesRead) min")))
        stats.append(.init(key: "booksFinished", label: t("Bücher abgeschlossen", "Books finished"), value: "\(reading.booksFinished)"))
        let cal = store.calendar
        let insights = store.knowledge.items.filter { range.contains(LocalDay($0.createdAt, calendar: cal)) }.count
        stats.append(.init(key: "insights", label: t("Neue Erkenntnisse", "New insights"), value: "\(insights)"))
        let completedGoals = store.goals.items.filter { g in g.completedAt.map { range.contains(LocalDay($0, calendar: cal)) } ?? false }.count
        stats.append(.init(key: "goalsCompleted", label: t("Ziele abgeschlossen", "Goals completed"), value: "\(completedGoals)"))
        let milestones = store.milestones.items.filter { $0.doneDay.map(range.contains) ?? false }.count
        stats.append(.init(key: "milestones", label: t("Meilensteine erreicht", "Milestones reached"), value: "\(milestones)"))
        let workouts = store.workouts.items.filter { range.contains($0.day) }
        stats.append(.init(key: "workouts", label: t("Trainings", "Workouts"),
                           value: t("\(workouts.count) · \(workouts.reduce(0) { $0 + $1.minutes }) Min.", "\(workouts.count) · \(workouts.reduce(0) { $0 + $1.minutes }) min")))
        let decisions = store.decisions.items.filter { range.contains($0.day) }.count
        stats.append(.init(key: "decisions", label: t("Dokumentierte Entscheidungen", "Documented decisions"), value: "\(decisions)"))
        let achievements = store.achievements.items.filter { range.contains($0.day) }.count
        stats.append(.init(key: "achievements", label: t("Erfolge", "Achievements"), value: "\(achievements)"))
        let challenges = store.challengeLogs.items.filter { range.contains($0.day) && $0.status == .completed }.count
        stats.append(.init(key: "challenges", label: t("Herausforderungen gemeistert", "Challenges completed"), value: "\(challenges)"))
        let journal = store.journal.items.filter { range.contains($0.day) }.count
        stats.append(.init(key: "journal", label: t("Journaleinträge", "Journal entries"), value: "\(journal)"))
        return stats
    }

    // MARK: On this day

    public struct Memory: Identifiable, Hashable, Sendable {
        public var id: String { "\(kind)|\(refID.uuidString)" }
        public let offsetLabel: String
        public let day: LocalDay
        public let kind: String
        public let title: String
        public let text: String
        public let refID: UUID
    }

    /// What was thought, planned and achieved 1 month, 3 months and n years ago.
    public static func onThisDay(store: PothosStore, today: LocalDay? = nil) -> [Memory] {
        let today = today ?? store.today
        var offsets: [(String, LocalDay)] = [
            (t("Vor einem Monat", "One month ago"), today.adding(months: -1)),
            (t("Vor drei Monaten", "Three months ago"), today.adding(months: -3))
        ]
        let earliest = AnalyticsEngine.earliestDay(store) ?? today
        var years = 1
        while today.adding(years: -years) >= earliest.adding(days: -1) && years <= 50 {
            offsets.append((years == 1 ? t("Vor einem Jahr", "One year ago") : t("Vor \(years) Jahren", "\(years) years ago"), today.adding(years: -years)))
            years += 1
        }
        var result: [Memory] = []
        let cal = store.calendar
        for (label, day) in offsets {
            for e in store.journal.items where e.day == day {
                result.append(Memory(offsetLabel: label, day: day, kind: e.kind.label, title: e.title.isBlank ? e.kind.label : e.title, text: e.body, refID: e.id))
            }
            if let m = store.morning(for: day) {
                let mission = store.dailyPlan(for: day)?.mission ?? ""
                result.append(Memory(offsetLabel: label, day: day, kind: t("Morgen-Check-in", "Morning check-in"),
                                     title: mission.isBlank ? t("Tagesmission", "Daily mission") : mission,
                                     text: m.answers["keyAction"] ?? "", refID: m.id))
            }
            if let e = store.evening(for: day) {
                let text = [e.answers["learned"], e.answers["proud"]].compactMap { $0 }.filter { !$0.isBlank }.joined(separator: "\n")
                if !text.isBlank {
                    result.append(Memory(offsetLabel: label, day: day, kind: t("Abendreflexion", "Evening reflection"), title: t("Gelernt & stolz", "Learned & proud"), text: text, refID: e.id))
                }
            }
            for d in store.decisions.items where d.day == day {
                result.append(Memory(offsetLabel: label, day: day, kind: t("Entscheidung", "Decision"), title: d.title, text: d.answers["rationale"] ?? "", refID: d.id))
            }
            for a in store.achievements.items where a.day == day {
                result.append(Memory(offsetLabel: label, day: day, kind: t("Erfolg", "Achievement"), title: a.title, text: a.details, refID: a.id))
            }
            for g in store.goals.items where LocalDay(g.createdAt, calendar: cal) == day {
                result.append(Memory(offsetLabel: label, day: day, kind: t("Ziel gesetzt", "Goal set"), title: g.title, text: g.motivation, refID: g.id))
            }
            for g in store.goals.items where g.completedAt.map({ LocalDay($0, calendar: cal) == day }) ?? false {
                result.append(Memory(offsetLabel: label, day: day, kind: t("Ziel erreicht", "Goal achieved"), title: g.title, text: g.successCriterion, refID: g.id))
            }
        }
        return result
    }
}

// MARK: - Annual report

public struct AnnualReport: Sendable {
    public struct Line: Hashable, Sendable, Identifiable {
        public var id: String { title + detail }
        public let title: String
        public let detail: String
    }
    public struct Section: Hashable, Sendable, Identifiable {
        public var id: String { title }
        public let title: String
        public let lines: [Line]
        public var text: String = ""
    }
    public let year: Int
    public let name: String
    public let kpis: [ReviewStat]
    public let sections: [Section]
}

@MainActor
public enum AnnualReportBuilder {
    private static func t(_ de: String, _ en: String) -> String { L(de, en).text }

    public static func build(store: PothosStore, year: Int) -> AnnualReport {
        let range = DayRange.year(containing: LocalDay(year: year, month: 1, day: 1))
        let cal = store.calendar
        let review = store.review(kind: .annual, periodStart: range.start)
        var sections: [AnnualReport.Section] = []
        func lines<T>(_ items: [T], _ map: (T) -> AnnualReport.Line) -> [AnnualReport.Line] { items.map(map) }

        let achievements = store.achievements.items.filter { range.contains($0.day) }.sorted { $0.day < $1.day }
        let successes = store.journal.items.filter { range.contains($0.day) && ($0.kind == .success || $0.kind == .careerMilestone || $0.kind == .personalMilestone) }
        sections.append(.init(title: t("Wichtigste Erfolge", "Key achievements"),
                              lines: lines(achievements) { .init(title: $0.title, detail: "\($0.day.string) · \($0.category.label)") }
                                + lines(successes) { .init(title: $0.title.isBlank ? $0.kind.label : $0.title, detail: $0.day.string) },
                              text: review?.answers["successes"] ?? ""))
        let setbacks = store.journal.items.filter { range.contains($0.day) && $0.kind == .setback }
        sections.append(.init(title: t("Wichtigste Rückschläge", "Key setbacks"),
                              lines: lines(setbacks) { .init(title: $0.title.isBlank ? $0.kind.label : $0.title, detail: $0.day.string) },
                              text: review?.answers["setbacks"] ?? ""))
        let completedGoals = store.goals.items.filter { g in g.completedAt.map { range.contains(LocalDay($0, calendar: cal)) } ?? false }
        sections.append(.init(title: t("Abgeschlossene Ziele", "Completed goals"),
                              lines: lines(completedGoals) { .init(title: $0.title, detail: $0.successCriterion) }))
        let fw = store.settings.firstWeekday
        let habitLines = store.habits.items.compactMap { h -> AnnualReport.Line? in
            let s = HabitEngine.stats(h, range: range, today: store.today, logs: store.logs(for: h.id), pauses: store.pauses.items, firstWeekday: fw)
            guard let rate = s.rate else { return nil }
            return .init(title: h.name, detail: NumberText.percent(rate) + " (\(s.completed)/\(s.due))")
        }
        sections.append(.init(title: t("Erfüllungsquoten", "Completion rates"), lines: habitLines))
        let books = store.books.items.filter { $0.status == .finished && ($0.finishDay.map(range.contains) ?? false) }.sorted { ($0.finishDay ?? range.end) < ($1.finishDay ?? range.end) }
        sections.append(.init(title: t("Gelesene Bücher", "Books read"),
                              lines: lines(books) { .init(title: $0.title, detail: $0.author + ($0.rating.map { " · " + String(repeating: "★", count: $0) } ?? "")) }))
        let insights = store.knowledge.items.filter { range.contains(LocalDay($0.createdAt, calendar: cal)) }
        sections.append(.init(title: t("Dokumentierte Erkenntnisse", "Documented insights"),
                              lines: lines(insights.filter(\.isFavorite).prefix(15).map { $0 }) { .init(title: $0.title, detail: $0.kind.label) },
                              text: t("\(insights.count) Erkenntnisse dokumentiert.", "\(insights.count) insights documented.")))
        let workouts = store.workouts.items.filter { range.contains($0.day) }
        let byKind = Dictionary(grouping: workouts, by: \.kind)
        sections.append(.init(title: t("Trainingsaktivitäten", "Training"),
                              lines: byKind.keys.sorted { $0.rawValue < $1.rawValue }.map { k in
                                  let list = byKind[k] ?? []
                                  return .init(title: k.label, detail: t("\(list.count) Einheiten · \(list.reduce(0) { $0 + $1.minutes }) Min.", "\(list.count) sessions · \(list.reduce(0) { $0 + $1.minutes }) min"))
                              }))
        let traitLines = store.traits.items.compactMap { trait -> AnnualReport.Line? in
            let a = store.assessments(for: trait.id).filter { range.contains($0.day) }
            guard let first = a.first, let last = a.last else { return nil }
            return .init(title: trait.name, detail: t("Selbsteinschätzung \(first.score) → \(last.score) (subjektiv)", "Self-assessment \(first.score) → \(last.score) (subjective)"))
        }
        sections.append(.init(title: t("Charakterentwicklung", "Character development"), lines: traitLines))
        let compLines = store.competencies.items.compactMap { c -> AnnualReport.Line? in
            let h = c.history.filter { range.contains($0.day) }
            guard let first = h.first, let last = h.last else { return nil }
            return .init(title: c.name, detail: "\(first.level) → \(last.level) / 5")
        }
        sections.append(.init(title: t("Berufliche Entwicklung", "Professional development"),
                              lines: compLines + store.credentials.items.filter { $0.state == .completed && ($0.day.map(range.contains) ?? false) }.map { .init(title: $0.title, detail: $0.kind.label) }))
        let snapshots = store.financialSnapshots.items.filter { range.contains($0.day) }.sorted { $0.day < $1.day }
        if let first = snapshots.first, let last = snapshots.last {
            let code = store.settings.currencyCode
            sections.append(.init(title: t("Finanzielle Entwicklung", "Financial development"),
                                  lines: [.init(title: t("Nettovermögen", "Net worth"),
                                                detail: "\(NumberText.currency(first.netWorth, code: code)) → \(NumberText.currency(last.netWorth, code: code))")]))
        }
        let valueChanges = store.values.items.flatMap { v in v.history.filter { range.contains(LocalDay($0.date, calendar: cal)) }.map { (v, $0) } }
        sections.append(.init(title: t("Entwicklung meiner Werte", "Development of my values"),
                              lines: store.selectedValues.map { .init(title: $0.name, detail: $0.meaning) },
                              text: valueChanges.isEmpty ? "" : t("\(valueChanges.count) Änderungen an Werten in diesem Jahr.", "\(valueChanges.count) changes to values this year.")))
        let decisions = store.decisions.items.filter { range.contains($0.day) }
        sections.append(.init(title: t("Wichtigste Entscheidungen", "Key decisions"),
                              lines: lines(decisions) { .init(title: $0.title, detail: "\($0.day.string) · \($0.status.label)") }))
        let memories = store.journal.items.filter { range.contains($0.day) && $0.isFavorite }
        sections.append(.init(title: t("Wichtigste Erinnerungen", "Key memories"),
                              lines: lines(memories) { .init(title: $0.title.isBlank ? $0.kind.label : $0.title, detail: $0.day.string) }))
        let visionChanges = store.visions.items.flatMap { v in v.versions.filter { range.contains(LocalDay($0.date, calendar: cal)) } }
        sections.append(.init(title: t("Änderungen der Lebensvision", "Changes to the life vision"), lines: [],
                              text: (review?.answers["visionChanges"]).flatMap { $0.nilIfBlank } ?? t("\(visionChanges.count) gespeicherte Vorversionen in diesem Jahr.", "\(visionChanges.count) saved previous versions this year.")))
        sections.append(.init(title: t("Strategische Ziele für das kommende Jahr", "Strategic goals for next year"),
                              lines: (review?.priorities ?? []).map { .init(title: $0, detail: "") },
                              text: review?.answers["nextYear"] ?? ""))
        return AnnualReport(year: year, name: store.profile.name, kpis: ReviewEngine.stats(store: store, range: range), sections: sections)
    }
}

// MARK: - 90-day programme

public struct ProgrammeState: Equatable, Sendable {
    public enum Phase: Int, Sendable, CaseIterable {
        case foundation = 1, expansion = 2, mastery = 3
        public var title: String {
            switch self {
            case .foundation: return L("Foundation", "Foundation").text
            case .expansion: return L("Expansion", "Expansion").text
            case .mastery: return L("Mastery", "Mastery").text
            }
        }
        public var dayRange: ClosedRange<Int> {
            switch self {
            case .foundation: return 1...30
            case .expansion: return 31...60
            case .mastery: return 61...90
            }
        }
    }
    /// 1…90 (clamped).
    public let day: Int
    public let week: Int
    public let phase: Phase
    public let progress: Double
    public let isFinished: Bool
}

public enum ProgrammeEngine {
    public static func state(_ p: TransformationProgramme, today: LocalDay) -> ProgrammeState {
        var elapsed = p.startDay.days(until: today) - p.pausedDays
        if p.status == .paused, let pause = p.pauseStartDay { elapsed -= max(0, pause.days(until: today)) }
        let day = (elapsed + 1).clamped(1, 90)
        let phase: ProgrammeState.Phase = day <= 30 ? .foundation : (day <= 60 ? .expansion : .mastery)
        let finished = elapsed + 1 > 90 || p.status == .completed
        return ProgrammeState(day: day, week: (day - 1) / 7 + 1, phase: phase, progress: Double(day) / 90, isFinished: finished)
    }
}
