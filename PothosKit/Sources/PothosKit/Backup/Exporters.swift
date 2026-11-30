import Foundation

/// RFC 4180 CSV writer (comma separated, UTF-8, quotes where needed).
public enum CSVWriter {
    public static func escape(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") || field.contains("\r") {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }

    public static func make(header: [String], rows: [[String]]) -> String {
        ([header] + rows).map { $0.map(escape).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n"
    }

    static func num(_ v: Double?) -> String {
        guard let v else { return "" }
        return v.rounded() == v ? String(Int(v)) : String(v)
    }
}

public enum CSVExport: String, CaseIterable, Sendable, Identifiable {
    case habitLogs, goals, checkIns, readingSessions, books, workouts, bodyLogs, finance, achievements

    @MainActor
    static func checkInRow(store: PothosStore, day: LocalDay) -> [String] {
        let m: MorningCheckIn? = store.morning(for: day)
        let e: EveningCheckIn? = store.evening(for: day)
        let mood: String = m?.mood.map { String($0) } ?? ""
        let energy: String = m?.energy.map { String($0) } ?? ""
        let mission: String = store.dailyPlan(for: day)?.mission ?? ""
        let achieved: String = e?.goalsAchieved?.rawValue ?? ""
        let kept: String = e?.promisesKept?.rawValue ?? ""
        var row: [String] = [day.string, mood, energy, mission, achieved, kept]
        for d in RatingDimension.allCases {
            let value: String = e?.rating(d).map { String($0) } ?? ""
            row.append(value)
        }
        return row
    }

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .habitLogs: return L("Gewohnheiten-Einträge", "Habit logs").text
        case .goals: return L("Ziele", "Goals").text
        case .checkIns: return L("Check-ins", "Check-ins").text
        case .readingSessions: return L("Lesesessions", "Reading sessions").text
        case .books: return L("Bücher", "Books").text
        case .workouts: return L("Trainings", "Workouts").text
        case .bodyLogs: return L("Körperwerte", "Body logs").text
        case .finance: return L("Vermögens-Snapshots", "Net worth snapshots").text
        case .achievements: return L("Erfolge", "Achievements").text
        }
    }

    public var fileName: String { "pothos-\(rawValue).csv" }

    @MainActor
    public func make(store: PothosStore) -> String {
        let n = CSVWriter.num
        switch self {
        case .habitLogs:
            let names = Dictionary(store.habits.items.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
            let rows = store.habitLogs.items.sorted { ($0.day, names[$0.habitID] ?? "") < ($1.day, names[$1.habitID] ?? "") }.map { log -> [String] in
                let habit = store.habits.item(log.habitID)
                let done = habit.map { HabitEngine.isCompleted($0, log: log) } ?? false
                return [log.day.string, names[log.habitID] ?? "", n(log.value), habit?.unitLabel ?? "", log.state.rawValue, done ? "1" : "0", log.note]
            }
            return CSVWriter.make(header: ["day", "habit", "value", "unit", "state", "completed", "note"], rows: rows)
        case .goals:
            let rows = store.goals.items.sorted { $0.sortIndex < $1.sortIndex }.map { g -> [String] in
                [g.title, g.status.rawValue, g.type.rawValue, store.lifeAreas.item(g.lifeAreaID)?.name ?? "", g.pillars.map(\.rawValue).joined(separator: "|"),
                 String(g.priority), g.startDay?.string ?? "", g.targetDay?.string ?? "", n(store.progress(of: g) * 100),
                 n(g.baselineValue), n(g.currentValue), n(g.targetValue), g.unit, g.nextAction, g.successCriterion]
            }
            return CSVWriter.make(header: ["title", "status", "type", "lifeArea", "pillars", "priority", "start", "target", "progressPercent", "baseline", "current", "targetValue", "unit", "nextAction", "successCriterion"], rows: rows)
        case .checkIns:
            let days = Set(store.mornings.items.map(\.day) + store.evenings.items.map(\.day)).sorted()
            let rows: [[String]] = days.map { day in Self.checkInRow(store: store, day: day) }
            return CSVWriter.make(header: ["day", "mood", "energyMorning", "mission", "goalsAchieved", "promisesKept"] + RatingDimension.allCases.map(\.rawValue), rows: rows)
        case .readingSessions:
            let rows = store.readingSessions.items.sorted { $0.day < $1.day }.map { s -> [String] in
                [s.day.string, store.books.item(s.bookID)?.title ?? "", String(s.pagesRead), s.endPosition.map(String.init) ?? "", String(s.minutes), s.insight, s.note]
            }
            return CSVWriter.make(header: ["day", "book", "pages", "endPosition", "minutes", "insight", "note"], rows: rows)
        case .books:
            let rows = store.books.items.sorted { $0.title < $1.title }.map { b -> [String] in
                [b.title, b.author, b.isbn, b.year.map(String.init) ?? "", b.format.rawValue, b.status.rawValue, b.pageCount.map(String.init) ?? "",
                 String(b.currentPage), b.startDay?.string ?? "", b.finishDay?.string ?? "", b.rating.map(String.init) ?? "", b.pillars.map(\.rawValue).joined(separator: "|")]
            }
            return CSVWriter.make(header: ["title", "author", "isbn", "year", "format", "status", "pages", "currentPage", "start", "finish", "rating", "pillars"], rows: rows)
        case .workouts:
            let rows = store.workouts.items.sorted { $0.day < $1.day }.map { w -> [String] in
                [w.day.string, w.kind.rawValue, String(w.minutes), n(w.distanceKm), w.intensity.map(String.init) ?? "", w.source, w.note]
            }
            return CSVWriter.make(header: ["day", "kind", "minutes", "distanceKm", "intensity", "source", "note"], rows: rows)
        case .bodyLogs:
            let rows = store.bodyLogs.items.sorted { $0.day < $1.day }.map { b -> [String] in
                [b.day.string, n(b.weightKg), n(b.sleepHours), b.recovery.map(String.init) ?? "", b.energy.map(String.init) ?? "", b.note]
            }
            return CSVWriter.make(header: ["day", "weightKg", "sleepHours", "recovery", "energy", "note"], rows: rows)
        case .finance:
            let rows = store.financialSnapshots.items.sorted { $0.day < $1.day }.map { s -> [String] in
                [s.day.string, n(s.cash), n(s.investments), n(s.otherAssets), n(s.liabilities), n(s.netWorth), n(s.monthlyExpenses), s.note]
            }
            return CSVWriter.make(header: ["day", "cash", "investments", "otherAssets", "liabilities", "netWorth", "monthlyExpenses", "note"], rows: rows)
        case .achievements:
            let rows = store.achievements.items.sorted { $0.day < $1.day }.map { a -> [String] in
                [a.day.string, a.title, a.category.rawValue, a.details, a.impact, a.evidence]
            }
            return CSVWriter.make(header: ["day", "title", "category", "details", "impact", "evidence"], rows: rows)
        }
    }
}

/// Markdown exports for journal, knowledge, decisions and reports.
public enum MarkdownExport {
    private static func t(_ de: String, _ en: String) -> String { L(de, en).text }

    public static func journal(_ entries: [JournalEntry]) -> String {
        var md = "# " + t("PÓTHOS – Journal", "PÓTHOS – Journal") + "\n\n"
        for e in entries.sorted(by: { ($0.day, $0.createdAt) < ($1.day, $1.createdAt) }) {
            md += "## \(e.day.string) · \(e.title.isBlank ? e.kind.label : e.title)\n\n"
            md += "*\(e.kind.label)*" + (e.tags.isEmpty ? "" : " · " + e.tags.map { "#\($0)" }.joined(separator: " ")) + (e.isFavorite ? " · ★" : "") + "\n\n"
            md += e.body.trimmed + "\n\n"
        }
        return md
    }

    public static func knowledge(_ entries: [KnowledgeEntry], bookTitle: (UUID) -> String? = { _ in nil }) -> String {
        var md = "# " + t("PÓTHOS – Wissen", "PÓTHOS – Knowledge") + "\n\n"
        for e in entries.sorted(by: { $0.createdAt < $1.createdAt }) {
            md += "## \(e.title.isBlank ? e.kind.label : e.title)\n\n"
            var meta = ["*\(e.kind.label)*"]
            if !e.source.isBlank { meta.append(t("Quelle: ", "Source: ") + e.source) }
            if let b = e.bookID.flatMap(bookTitle) { meta.append(t("Buch: ", "Book: ") + b) }
            if !e.tags.isEmpty { meta.append(e.tags.map { "#\($0)" }.joined(separator: " ")) }
            md += meta.joined(separator: " · ") + "\n\n"
            md += e.body.trimmed + "\n\n"
        }
        return md
    }

    public static func decision(_ d: StrategicDecision) -> String {
        var md = "# \(d.title)\n\n*\(d.day.string) · \(d.status.label) · \(d.reversibility.label)*\n\n"
        for q in QuestionCatalog.decision {
            if let a = d.answers[q.key], !a.isBlank { md += "### \(q.prompt.text)\n\n\(a.trimmed)\n\n" }
        }
        if !d.options.isEmpty {
            md += "### " + t("Optionen", "Options") + "\n\n"
            for o in d.options {
                let chosen = o.id == d.chosenOptionID ? " ✓" : ""
                let score = d.matrixScore(for: o).map { " – \(Int($0.rounded()))/100" } ?? ""
                md += "- **\(o.title)**\(chosen)\(score)\n"
                if !o.pros.isBlank { md += "  - " + t("Pro: ", "Pro: ") + o.pros + "\n" }
                if !o.cons.isBlank { md += "  - " + t("Contra: ", "Con: ") + o.cons + "\n" }
            }
            md += "\n"
        }
        if let p = d.probability { md += t("Geschätzte Erfolgswahrscheinlichkeit: ", "Estimated probability of success: ") + "\(p) %\n\n" }
        if let r = d.review {
            md += "### " + t("Review", "Review") + " (\(r.day.string))\n\n"
            md += t("Tatsächliches Ergebnis: ", "Actual outcome: ") + r.actualOutcome + "\n\n"
            md += t("Entscheidungsqualität: ", "Decision quality: ") + "\(r.processQuality)/10 · " + t("Ergebnisqualität: ", "Outcome quality: ") + "\(r.outcomeQuality)/10\n\n"
            if !r.lessons.isBlank { md += t("Lehren: ", "Lessons: ") + r.lessons + "\n\n" }
        }
        return md
    }

    public static func achievements(_ list: [Achievement]) -> String {
        var md = "# " + t("Erfolgsjournal", "Achievement journal") + "\n\n"
        for a in list.sorted(by: { $0.day > $1.day }) {
            md += "## \(a.title)\n\n*\(a.day.string) · \(a.category.label)*\n\n"
            if !a.details.isBlank { md += a.details + "\n\n" }
            if !a.impact.isBlank { md += "**" + t("Wirkung", "Impact") + ":** " + a.impact + "\n\n" }
            if !a.evidence.isBlank { md += "**" + t("Nachweis", "Evidence") + ":** " + a.evidence + "\n\n" }
        }
        return md
    }

    public static func annualReport(_ report: AnnualReport) -> String {
        var md = "# " + t("Jahresbericht", "Annual report") + " \(report.year)\n\n"
        if !report.name.isBlank { md += "*\(report.name) · PÓTHOS – The Art of Becoming*\n\n" }
        md += "## " + t("Kennzahlen", "Key figures") + "\n\n| | |\n|---|---|\n"
        for k in report.kpis { md += "| \(k.label) | \(k.value) |\n" }
        md += "\n"
        for s in report.sections {
            md += "## \(s.title)\n\n"
            if !s.text.isBlank { md += s.text.trimmed + "\n\n" }
            for l in s.lines { md += "- **\(l.title)**" + (l.detail.isBlank ? "" : " – \(l.detail)") + "\n" }
            if s.lines.isEmpty && s.text.isBlank { md += "–\n" }
            md += "\n"
        }
        md += "---\n\n" + t("Subjektive Selbsteinschätzungen und dokumentierte Aktivitäten – keine wissenschaftliche Messung.",
                             "Subjective self-assessments and documented activities – not a scientific measurement.") + "\n"
        return md
    }

    public static func review(_ review: Review, questions: [Question]) -> String {
        var md = "# \(review.kind.label) – \(ReviewEngineTitle.title(review))\n\n"
        for q in questions {
            if let a = review.answers[q.key], !a.isBlank { md += "### \(q.prompt.text)\n\n\(a.trimmed)\n\n" }
        }
        if !review.priorities.isEmpty {
            md += "### " + t("Prioritäten", "Priorities") + "\n\n" + review.priorities.map { "- \($0)" }.joined(separator: "\n") + "\n\n"
        }
        if !review.stats.isEmpty {
            md += "### " + t("Statistik", "Statistics") + "\n\n" + review.stats.keys.sorted().map { "- \($0): \(review.stats[$0] ?? "")" }.joined(separator: "\n") + "\n"
        }
        return md
    }
}

enum ReviewEngineTitle {
    static func title(_ r: Review) -> String { "\(r.periodStart.string) – \(r.periodEnd.string)" }
}
