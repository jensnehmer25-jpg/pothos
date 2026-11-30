import Foundation

// MARK: - Philosophical pillars

public enum Pillar: String, Codable, Sendable, LabeledEnum {
    case alexander, aristotle, aurelius, machiavelli

    public var localized: L {
        switch self {
        case .alexander: return L("Alexander", "Alexander")
        case .aristotle: return L("Aristoteles", "Aristotle")
        case .aurelius: return L("Marcus Aurelius", "Marcus Aurelius")
        case .machiavelli: return L("Machiavelli", "Machiavelli")
        }
    }

    public var theme: L {
        switch self {
        case .alexander: return L("Vision & Ambition", "Vision & Ambition")
        case .aristotle: return L("Intellekt & Weisheit", "Intellect & Wisdom")
        case .aurelius: return L("Disziplin & Handlung", "Discipline & Action")
        case .machiavelli: return L("Strategie & Selbstbeherrschung", "Strategy & Self-Mastery")
        }
    }

    /// Short creed shown with the pillar.
    public var creed: L {
        switch self {
        case .alexander: return L("Träume wie Alexander.", "Dream like Alexander.")
        case .aristotle: return L("Denke wie Aristoteles.", "Think like Aristotle.")
        case .aurelius: return L("Handle mit Entschlossenheit.", "Act with determination.")
        case .machiavelli: return L("Beherrsche dich wie Machiavelli.", "Master yourself like Machiavelli.")
        }
    }

    public var symbol: String {
        switch self {
        case .alexander: return "flag"
        case .aristotle: return "book.closed"
        case .aurelius: return "shield"
        case .machiavelli: return "crown"
        }
    }
}

// MARK: - Goals

public enum GoalStatus: String, Codable, Sendable, LabeledEnum {
    case planned, active, onTrack, atRisk, delayed, paused, completed, discarded

    public var localized: L {
        switch self {
        case .planned: return L("Geplant", "Planned")
        case .active: return L("Aktiv", "Active")
        case .onTrack: return L("Im Plan", "On track")
        case .atRisk: return L("Gefährdet", "At risk")
        case .delayed: return L("Verzögert", "Delayed")
        case .paused: return L("Pausiert", "Paused")
        case .completed: return L("Abgeschlossen", "Completed")
        case .discarded: return L("Verworfen", "Discarded")
        }
    }

    /// Goals that are being pursued right now.
    public var isOpen: Bool { [.active, .onTrack, .atRisk, .delayed].contains(self) }
    /// Goals that are finished one way or the other (archive).
    public var isClosed: Bool { self == .completed || self == .discarded }

    public var symbol: String {
        switch self {
        case .planned: return "calendar"
        case .active: return "play.circle"
        case .onTrack: return "checkmark.circle"
        case .atRisk: return "exclamationmark.triangle"
        case .delayed: return "clock.badge.exclamationmark"
        case .paused: return "pause.circle"
        case .completed: return "checkmark.seal"
        case .discarded: return "xmark.circle"
        }
    }
}

public enum GoalType: String, Codable, Sendable, LabeledEnum {
    case oneTime, quantitative, qualitative, milestone, recurring, financial, learning, fitness, project, vision

    public var localized: L {
        switch self {
        case .oneTime: return L("Einmalige Aufgabe", "One-time task")
        case .quantitative: return L("Quantitatives Ziel", "Quantitative goal")
        case .qualitative: return L("Qualitatives Ziel", "Qualitative goal")
        case .milestone: return L("Meilensteinbasiert", "Milestone-based")
        case .recurring: return L("Wiederkehrendes Ziel", "Recurring goal")
        case .financial: return L("Finanzielles Ziel", "Financial goal")
        case .learning: return L("Lernziel", "Learning goal")
        case .fitness: return L("Fitnessziel", "Fitness goal")
        case .project: return L("Projekt", "Project")
        case .vision: return L("Langfristige Vision", "Long-term vision")
        }
    }
}

// MARK: - Habits

public enum HabitTracking: String, Codable, Sendable, LabeledEnum {
    case check, count, duration, amount, percent, custom

    public var localized: L {
        switch self {
        case .check: return L("Erledigt / nicht erledigt", "Done / not done")
        case .count: return L("Anzahl", "Count")
        case .duration: return L("Dauer (Minuten)", "Duration (minutes)")
        case .amount: return L("Menge", "Amount")
        case .percent: return L("Prozent", "Percent")
        case .custom: return L("Eigene Einheit", "Custom unit")
        }
    }

    public var defaultUnit: L {
        switch self {
        case .check: return L("", "")
        case .count: return L("×", "×")
        case .duration: return L("Min.", "min")
        case .amount: return L("", "")
        case .percent: return L("%", "%")
        case .custom: return L("", "")
        }
    }
}

public enum HabitDirection: String, Codable, Sendable, LabeledEnum {
    case build, reduce
    public var localized: L {
        switch self {
        case .build: return L("Aufbauen (mindestens)", "Build (at least)")
        case .reduce: return L("Reduzieren (höchstens)", "Reduce (at most)")
        }
    }
}

public enum ScheduleKind: String, Codable, Sendable, LabeledEnum {
    case daily, weekdays, specificDays, timesPerWeek, timesPerMonth

    public var localized: L {
        switch self {
        case .daily: return L("Täglich", "Daily")
        case .weekdays: return L("Werktags", "Weekdays")
        case .specificDays: return L("Bestimmte Wochentage", "Specific weekdays")
        case .timesPerWeek: return L("× pro Woche", "× per week")
        case .timesPerMonth: return L("× pro Monat", "× per month")
        }
    }

    /// Schedules evaluated per day (as opposed to per week / month).
    public var isDayBased: Bool { self == .daily || self == .weekdays || self == .specificDays }
}

public enum HabitLogState: String, Codable, Sendable, LabeledEnum {
    /// A value was recorded (completion depends on target and direction).
    case recorded
    /// Consciously skipped – neutral, neither success nor failure.
    case skipped

    public var localized: L {
        switch self {
        case .recorded: return L("Erfasst", "Recorded")
        case .skipped: return L("Bewusst ausgelassen", "Consciously skipped")
        }
    }
}

public enum PauseReason: String, Codable, Sendable, LabeledEnum {
    case vacation, illness, recovery, other
    public var localized: L {
        switch self {
        case .vacation: return L("Urlaub", "Vacation")
        case .illness: return L("Krankheit", "Illness")
        case .recovery: return L("Regeneration", "Recovery")
        case .other: return L("Sonstiges", "Other")
        }
    }
    public var symbol: String {
        switch self {
        case .vacation: return "sun.max"
        case .illness: return "cross.case"
        case .recovery: return "leaf"
        case .other: return "pause.circle"
        }
    }
}

// MARK: - Check-ins

public enum TriState: String, Codable, Sendable, LabeledEnum {
    case yes, partly, no
    public var localized: L {
        switch self {
        case .yes: return L("Ja", "Yes")
        case .partly: return L("Teilweise", "Partly")
        case .no: return L("Nein", "No")
        }
    }
    public var score: Double {
        switch self {
        case .yes: return 1
        case .partly: return 0.5
        case .no: return 0
        }
    }
}

public enum RatingDimension: String, Codable, Sendable, LabeledEnum {
    case energy, focus, discipline, selfControl, courage, productivity, satisfaction
    public var localized: L {
        switch self {
        case .energy: return L("Energie", "Energy")
        case .focus: return L("Konzentration", "Focus")
        case .discipline: return L("Disziplin", "Discipline")
        case .selfControl: return L("Selbstbeherrschung", "Self-control")
        case .courage: return L("Mut", "Courage")
        case .productivity: return L("Produktivität", "Productivity")
        case .satisfaction: return L("Zufriedenheit", "Satisfaction")
        }
    }
}

public enum CheckInMode: String, Codable, Sendable, LabeledEnum {
    case short, full
    public var localized: L {
        switch self {
        case .short: return L("Kurz", "Short")
        case .full: return L("Ausführlich", "Full")
        }
    }
}

// MARK: - Character

public enum ChallengeCategory: String, Codable, Sendable, LabeledEnum {
    case courage, discipline, strategy, intellect, selfControl, integrity
    public var localized: L {
        switch self {
        case .courage: return L("Mut", "Courage")
        case .discipline: return L("Disziplin", "Discipline")
        case .strategy: return L("Strategie", "Strategy")
        case .intellect: return L("Intellekt", "Intellect")
        case .selfControl: return L("Selbstbeherrschung", "Self-control")
        case .integrity: return L("Integrität", "Integrity")
        }
    }
    public var pillar: Pillar {
        switch self {
        case .courage: return .alexander
        case .discipline, .selfControl: return .aurelius
        case .strategy: return .machiavelli
        case .intellect, .integrity: return .aristotle
        }
    }
}

public enum ChallengeStatus: String, Codable, Sendable, LabeledEnum {
    case accepted, completed, declined
    public var localized: L {
        switch self {
        case .accepted: return L("Angenommen", "Accepted")
        case .completed: return L("Gemeistert", "Completed")
        case .declined: return L("Abgelehnt", "Declined")
        }
    }
}

public enum ChallengeFrequency: String, Codable, Sendable, LabeledEnum {
    case off, daily, weekly
    public var localized: L {
        switch self {
        case .off: return L("Aus", "Off")
        case .daily: return L("Täglich", "Daily")
        case .weekly: return L("Wöchentlich", "Weekly")
        }
    }
}

// MARK: - Library

public enum ReadingStatus: String, Codable, Sendable, LabeledEnum {
    case wishlist, next, reading, paused, finished, abandoned, reread
    public var localized: L {
        switch self {
        case .wishlist: return L("Leseliste", "Reading list")
        case .next: return L("Als Nächstes lesen", "Up next")
        case .reading: return L("Aktuell am Lesen", "Currently reading")
        case .paused: return L("Pausiert", "Paused")
        case .finished: return L("Abgeschlossen", "Finished")
        case .abandoned: return L("Abgebrochen", "Abandoned")
        case .reread: return L("Erneut lesen", "Re-read")
        }
    }
    public var symbol: String {
        switch self {
        case .wishlist: return "list.bullet"
        case .next: return "arrow.right.circle"
        case .reading: return "book"
        case .paused: return "pause.circle"
        case .finished: return "checkmark.seal"
        case .abandoned: return "xmark.circle"
        case .reread: return "arrow.counterclockwise"
        }
    }
}

public enum BookFormat: String, Codable, Sendable, LabeledEnum {
    case physical, ebook, audiobook
    public var localized: L {
        switch self {
        case .physical: return L("Gedruckt", "Print")
        case .ebook: return L("E-Book", "E-book")
        case .audiobook: return L("Hörbuch", "Audiobook")
        }
    }
}

public enum BookNoteKind: String, Codable, Sendable, LabeledEnum {
    case note, quote, insight, action
    public var localized: L {
        switch self {
        case .note: return L("Notiz", "Note")
        case .quote: return L("Zitat", "Quote")
        case .insight: return L("Erkenntnis", "Insight")
        case .action: return L("Umsetzungsschritt", "Action step")
        }
    }
    public var symbol: String {
        switch self {
        case .note: return "note.text"
        case .quote: return "quote.opening"
        case .insight: return "lightbulb"
        case .action: return "arrow.right.circle"
        }
    }
}

public enum KnowledgeKind: String, Codable, Sendable, LabeledEnum {
    case idea, philosophy, quote, professional, strategicModel, experience, mentalModel, principle, conversation, observation
    public var localized: L {
        switch self {
        case .idea: return L("Idee", "Idea")
        case .philosophy: return L("Philosophischer Gedanke", "Philosophical thought")
        case .quote: return L("Zitat", "Quote")
        case .professional: return L("Berufliche Erkenntnis", "Professional insight")
        case .strategicModel: return L("Strategisches Modell", "Strategic model")
        case .experience: return L("Persönliche Erfahrung", "Personal experience")
        case .mentalModel: return L("Mentales Modell", "Mental model")
        case .principle: return L("Entscheidungsprinzip", "Decision principle")
        case .conversation: return L("Gesprächsnotiz", "Conversation note")
        case .observation: return L("Beobachtung", "Observation")
        }
    }
    public var symbol: String {
        switch self {
        case .idea: return "lightbulb"
        case .philosophy: return "building.columns"
        case .quote: return "quote.opening"
        case .professional: return "briefcase"
        case .strategicModel: return "square.grid.3x3"
        case .experience: return "person"
        case .mentalModel: return "brain"
        case .principle: return "scale.3d"
        case .conversation: return "bubble.left.and.bubble.right"
        case .observation: return "eye"
        }
    }
}

public enum ReviewInterval: String, Codable, Sendable, LabeledEnum {
    case none, day, week, month, quarter
    public var localized: L {
        switch self {
        case .none: return L("Keine Wiederholung", "No repetition")
        case .day: return L("Nach einem Tag", "After one day")
        case .week: return L("Nach einer Woche", "After one week")
        case .month: return L("Nach einem Monat", "After one month")
        case .quarter: return L("Nach drei Monaten", "After three months")
        }
    }
    public func next(after day: LocalDay) -> LocalDay? {
        switch self {
        case .none: return nil
        case .day: return day.adding(days: 1)
        case .week: return day.adding(days: 7)
        case .month: return day.adding(months: 1)
        case .quarter: return day.adding(months: 3)
        }
    }
}

// MARK: - Journal & reviews

public enum JournalKind: String, Codable, Sendable, LabeledEnum {
    case free, daily, weekly, philosophical, careerMilestone, personalMilestone, insight, decision, challenge, success, setback, gratitude
    public var localized: L {
        switch self {
        case .free: return L("Freier Eintrag", "Free entry")
        case .daily: return L("Tagesreflexion", "Daily reflection")
        case .weekly: return L("Wochenreflexion", "Weekly reflection")
        case .philosophical: return L("Philosophische Reflexion", "Philosophical reflection")
        case .careerMilestone: return L("Beruflicher Meilenstein", "Career milestone")
        case .personalMilestone: return L("Persönlicher Meilenstein", "Personal milestone")
        case .insight: return L("Erkenntnis", "Insight")
        case .decision: return L("Entscheidung", "Decision")
        case .challenge: return L("Herausforderung", "Challenge")
        case .success: return L("Erfolg", "Success")
        case .setback: return L("Rückschlag", "Setback")
        case .gratitude: return L("Dankbarkeit", "Gratitude")
        }
    }
    public var symbol: String {
        switch self {
        case .free: return "square.and.pencil"
        case .daily: return "sun.horizon"
        case .weekly: return "calendar"
        case .philosophical: return "building.columns"
        case .careerMilestone: return "briefcase"
        case .personalMilestone: return "flag"
        case .insight: return "lightbulb"
        case .decision: return "arrow.triangle.branch"
        case .challenge: return "mountain.2"
        case .success: return "star"
        case .setback: return "arrow.uturn.down"
        case .gratitude: return "heart"
        }
    }
}

public enum ReviewKind: String, Codable, Sendable, LabeledEnum {
    case weekly, monthly, quarterly, annual
    public var localized: L {
        switch self {
        case .weekly: return L("Wochenreview", "Weekly review")
        case .monthly: return L("Monatsreview", "Monthly review")
        case .quarterly: return L("Quartalsreview", "Quarterly review")
        case .annual: return L("Jahresreview", "Annual review")
        }
    }
    public var symbol: String {
        switch self {
        case .weekly: return "calendar.badge.clock"
        case .monthly: return "calendar"
        case .quarterly: return "square.grid.2x2"
        case .annual: return "book.pages"
        }
    }
}

// MARK: - Decisions

public enum DecisionStatus: String, Codable, Sendable, LabeledEnum {
    case open, decided, reviewed
    public var localized: L {
        switch self {
        case .open: return L("Offen", "Open")
        case .decided: return L("Entschieden", "Decided")
        case .reviewed: return L("Überprüft", "Reviewed")
        }
    }
}

public enum Reversibility: String, Codable, Sendable, LabeledEnum {
    case unclear, reversible, irreversible
    public var localized: L {
        switch self {
        case .unclear: return L("Unklar", "Unclear")
        case .reversible: return L("Umkehrbar (Two-way door)", "Reversible (two-way door)")
        case .irreversible: return L("Unumkehrbar (One-way door)", "Irreversible (one-way door)")
        }
    }
}

// MARK: - Career

public enum AchievementCategory: String, Codable, Sendable, LabeledEnum {
    case project, responsibility, improvement, feedback, presentation, problem, skill, milestone
    public var localized: L {
        switch self {
        case .project: return L("Projekt abgeschlossen", "Project completed")
        case .responsibility: return L("Verantwortung übernommen", "Responsibility taken")
        case .improvement: return L("Verbesserung erzielt", "Improvement achieved")
        case .feedback: return L("Positive Rückmeldung", "Positive feedback")
        case .presentation: return L("Präsentation", "Presentation")
        case .problem: return L("Komplexe Herausforderung gelöst", "Complex problem solved")
        case .skill: return L("Fähigkeit erworben", "Skill acquired")
        case .milestone: return L("Meilenstein erreicht", "Milestone reached")
        }
    }
}

public enum CredentialKind: String, Codable, Sendable, LabeledEnum {
    case certification, training, degree
    public var localized: L {
        switch self {
        case .certification: return L("Zertifizierung", "Certification")
        case .training: return L("Weiterbildung", "Training")
        case .degree: return L("Abschluss", "Degree")
        }
    }
}

public enum ProgressState: String, Codable, Sendable, LabeledEnum {
    case planned, inProgress, completed
    public var localized: L {
        switch self {
        case .planned: return L("Geplant", "Planned")
        case .inProgress: return L("In Arbeit", "In progress")
        case .completed: return L("Abgeschlossen", "Completed")
        }
    }
}

// MARK: - Finance & fitness

public enum FinancialGoalKind: String, Codable, Sendable, LabeledEnum {
    case monthlySavings, investment, netWorth, reserve, purchase, independence
    public var localized: L {
        switch self {
        case .monthlySavings: return L("Monatliches Sparziel", "Monthly savings")
        case .investment: return L("Investitionsziel", "Investment goal")
        case .netWorth: return L("Vermögensziel", "Net worth goal")
        case .reserve: return L("Finanzielle Rücklage", "Emergency reserve")
        case .purchase: return L("Größere Anschaffung", "Major purchase")
        case .independence: return L("Finanzielle Unabhängigkeit", "Financial independence")
        }
    }
}

public enum WorkoutKind: String, Codable, Sendable, LabeledEnum {
    case strength, endurance, running, rowing, swimming, cycling, mobility, other
    public var localized: L {
        switch self {
        case .strength: return L("Krafttraining", "Strength")
        case .endurance: return L("Ausdauer", "Endurance")
        case .running: return L("Laufen", "Running")
        case .rowing: return L("Rudern", "Rowing")
        case .swimming: return L("Schwimmen", "Swimming")
        case .cycling: return L("Radfahren", "Cycling")
        case .mobility: return L("Mobilität", "Mobility")
        case .other: return L("Sonstiges", "Other")
        }
    }
    public var symbol: String {
        switch self {
        case .strength: return "dumbbell"
        case .endurance: return "heart"
        case .running: return "figure.run"
        case .rowing: return "figure.rower"
        case .swimming: return "figure.pool.swim"
        case .cycling: return "bicycle"
        case .mobility: return "figure.flexibility"
        case .other: return "figure.mixed.cardio"
        }
    }
    public var isEndurance: Bool { self != .strength && self != .mobility && self != .other }
}

public enum ProgrammeStatus: String, Codable, Sendable, LabeledEnum {
    case active, paused, completed, cancelled
    public var localized: L {
        switch self {
        case .active: return L("Aktiv", "Active")
        case .paused: return L("Pausiert", "Paused")
        case .completed: return L("Abgeschlossen", "Completed")
        case .cancelled: return L("Beendet", "Stopped")
        }
    }
}

public enum ReminderRepeat: String, Codable, Sendable, LabeledEnum {
    case once, daily, weekly, monthly
    public var localized: L {
        switch self {
        case .once: return L("Einmalig", "Once")
        case .daily: return L("Täglich", "Daily")
        case .weekly: return L("Wöchentlich", "Weekly")
        case .monthly: return L("Monatlich", "Monthly")
        }
    }
}

public enum Appearance: String, Codable, Sendable, LabeledEnum {
    case system, dark, light
    public var localized: L {
        switch self {
        case .system: return L("System", "System")
        case .dark: return L("Dunkel", "Dark")
        case .light: return L("Hell (Pergament)", "Light (parchment)")
        }
    }
}
