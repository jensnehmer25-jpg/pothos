import Foundation

/// In-app navigation targets (notifications, widgets, mentor actions).
public enum DeepLink: Hashable, Sendable {
    case today
    case morningCheckIn
    case eveningCheckIn
    case library
    case book(UUID)
    case review(ReviewKind)
    case goal(UUID)
    case decision(UUID)
    case knowledgeReview
    case habits
    case strategy
    case journal

    public var url: String {
        switch self {
        case .today: return "pothos://today"
        case .morningCheckIn: return "pothos://checkin/morning"
        case .eveningCheckIn: return "pothos://checkin/evening"
        case .library: return "pothos://library"
        case .book(let id): return "pothos://book/\(id.uuidString)"
        case .review(let kind): return "pothos://review/\(kind.rawValue)"
        case .goal(let id): return "pothos://goal/\(id.uuidString)"
        case .decision(let id): return "pothos://decision/\(id.uuidString)"
        case .knowledgeReview: return "pothos://knowledge/review"
        case .habits: return "pothos://habits"
        case .strategy: return "pothos://strategy"
        case .journal: return "pothos://journal"
        }
    }

    public init?(url: String) {
        guard url.hasPrefix("pothos://") else { return nil }
        let parts = url.dropFirst("pothos://".count).split(separator: "/").map(String.init)
        guard let head = parts.first else { return nil }
        let arg = parts.count > 1 ? parts[1] : nil
        switch head {
        case "today": self = .today
        case "checkin": self = arg == "evening" ? .eveningCheckIn : .morningCheckIn
        case "library": self = .library
        case "book": guard let a = arg, let id = UUID(uuidString: a) else { return nil }; self = .book(id)
        case "review": guard let a = arg, let k = ReviewKind(rawValue: a) else { return nil }; self = .review(k)
        case "goal": guard let a = arg, let id = UUID(uuidString: a) else { return nil }; self = .goal(id)
        case "decision": guard let a = arg, let id = UUID(uuidString: a) else { return nil }; self = .decision(id)
        case "knowledge": self = .knowledgeReview
        case "habits": self = .habits
        case "strategy": self = .strategy
        case "journal": self = .journal
        default: return nil
        }
    }
}

/// Platform-independent description of a local notification.
public struct PlannedNotification: Hashable, Sendable, Identifiable {
    public enum Trigger: Hashable, Sendable {
        /// Repeats daily at hour:minute.
        case daily(hour: Int, minute: Int)
        /// Repeats weekly; ISO weekday 1 = Monday … 7 = Sunday.
        case weekly(isoWeekday: Int, hour: Int, minute: Int)
        /// Repeats yearly on month/day.
        case yearly(month: Int, day: Int, hour: Int, minute: Int)
        /// Fires once on a calendar day at hour:minute (local time, DST safe).
        case once(day: LocalDay, hour: Int, minute: Int)
    }

    /// Stable identifier – re-planning replaces instead of duplicating.
    public let id: String
    public let title: String
    public let body: String
    public let trigger: Trigger
    public let deepLink: String
    public let category: String

    public var repeats: Bool {
        if case .once = trigger { return false }
        return true
    }

    /// Apple's `Calendar` weekday (1 = Sunday … 7 = Saturday) for an ISO weekday.
    public static func appleWeekday(fromISO iso: Int) -> Int { iso % 7 + 1 }
}

/// Inputs for planning (snapshot of the relevant store data).
public struct NotificationContext: Sendable {
    public var settings: AppSettings
    public var goals: [Goal] = []
    public var milestones: [Milestone] = []
    public var decisions: [StrategicDecision] = []
    public var knowledge: [KnowledgeEntry] = []
    public var habits: [Habit] = []
    public var reminders: [Reminder] = []
    public var currentBookTitle: String?
    public init(settings: AppSettings) { self.settings = settings }
}

/// Computes the complete set of local notifications. Pure and testable.
///
/// * iOS keeps at most 64 pending requests per app – the plan is capped at
///   `limit` (default 60), repeating core rituals first, then one-off
///   notifications by date.
/// * "Last day of month/quarter" cannot be expressed as a repeating trigger,
///   so the next occurrences are planned as one-off notifications; the app
///   re-plans on every launch and data change.
/// * All triggers are calendar based (local wall-clock time), so they follow
///   time zone and DST changes automatically.
public enum NotificationPlanner {
    public static let prefix = "pothos."
    public static let categoryRitual = "POTHOS_RITUAL"
    public static let categoryGeneral = "POTHOS_GENERAL"

    public static func plan(_ ctx: NotificationContext, now: Date, calendar: Calendar = .current, limit: Int = 60) -> [PlannedNotification] {
        let s = ctx.settings
        let lang = s.language
        let today = LocalDay(now, calendar: calendar)
        var repeating: [PlannedNotification] = []
        var oneOff: [(date: Date, item: PlannedNotification)] = []

        func isFuture(_ day: LocalDay, _ h: Int, _ m: Int) -> Date? {
            guard let d = day.date(hour: h, minute: m, calendar: calendar), d > now else { return nil }
            return d
        }

        let morning = s.notification(.morning)
        if morning.enabled {
            repeating.append(.init(id: prefix + "morning",
                                   title: L("Morgenritual", "Morning ritual")(lang),
                                   body: L("Ein neuer Tag. Welche Handlung bringt dich heute deinem zukünftigen Ich näher?",
                                           "A new day. Which action brings you closer to your future self today?")(lang),
                                   trigger: .daily(hour: morning.hour, minute: morning.minute),
                                   deepLink: DeepLink.morningCheckIn.url, category: categoryRitual))
        }
        let evening = s.notification(.evening)
        if evening.enabled {
            repeating.append(.init(id: prefix + "evening",
                                   title: L("Abendreflexion", "Evening reflection")(lang),
                                   body: L("Welche Entscheidungen haben heute deinen Charakter geformt? Zeit für deine Reflexion.",
                                           "Which decisions shaped your character today? Time for your reflection.")(lang),
                                   trigger: .daily(hour: evening.hour, minute: evening.minute),
                                   deepLink: DeepLink.eveningCheckIn.url, category: categoryRitual))
        }
        let reading = s.notification(.reading)
        if reading.enabled {
            var body = L("Wissen entfaltet seinen Wert, wenn du es in Handlungen übersetzt.",
                         "Knowledge unfolds its value when you translate it into action.")(lang)
            if let title = ctx.currentBookTitle { body += " – " + title }
            repeating.append(.init(id: prefix + "reading", title: L("Lesezeit", "Reading time")(lang), body: body,
                                   trigger: .daily(hour: reading.hour, minute: reading.minute),
                                   deepLink: DeepLink.library.url, category: categoryRitual))
        }
        let weekly = s.notification(.weeklyReview)
        if weekly.enabled {
            repeating.append(.init(id: prefix + "review.weekly", title: L("Wochenreview", "Weekly review")(lang),
                                   body: L("Überprüfe deine Strategie. Was hat dich diese Woche deinen Zielen nähergebracht?",
                                           "Review your strategy. What brought you closer to your goals this week?")(lang),
                                   trigger: .weekly(isoWeekday: (weekly.weekday ?? 7).clamped(1, 7), hour: weekly.hour, minute: weekly.minute),
                                   deepLink: DeepLink.review(.weekly).url, category: categoryGeneral))
        }
        let annual = s.notification(.annualReview)
        if annual.enabled {
            repeating.append(.init(id: prefix + "review.annual", title: L("Jahresreview", "Annual review")(lang),
                                   body: L("Ein Jahr deines Werdens. Zeit für deinen persönlichen Jahresbericht.",
                                           "A year of becoming. Time for your personal annual report.")(lang),
                                   trigger: .yearly(month: 12, day: 31, hour: annual.hour, minute: annual.minute),
                                   deepLink: DeepLink.review(.annual).url, category: categoryGeneral))
        }
        for habit in ctx.habits where !habit.isArchived {
            guard let r = habit.reminder, r.enabled else { continue }
            repeating.append(.init(id: prefix + "habit.\(habit.id.uuidString)", title: habit.name,
                                   body: L("Eine kleine Handlung, die deinen Charakter formt.", "A small action that shapes your character.")(lang),
                                   trigger: .daily(hour: r.hour, minute: r.minute),
                                   deepLink: DeepLink.habits.url, category: categoryGeneral))
        }
        for reminder in ctx.reminders where reminder.isEnabled {
            let id = prefix + "reminder.\(reminder.id.uuidString)"
            let title = reminder.title.isBlank ? "PÓTHOS" : reminder.title
            switch reminder.repeatRule {
            case .once:
                if let d = isFuture(reminder.day, reminder.hour, reminder.minute) {
                    oneOff.append((d, .init(id: id, title: title, body: reminder.body, trigger: .once(day: reminder.day, hour: reminder.hour, minute: reminder.minute), deepLink: reminder.deepLink, category: categoryGeneral)))
                }
            case .daily:
                repeating.append(.init(id: id, title: title, body: reminder.body, trigger: .daily(hour: reminder.hour, minute: reminder.minute), deepLink: reminder.deepLink, category: categoryGeneral))
            case .weekly:
                repeating.append(.init(id: id, title: title, body: reminder.body, trigger: .weekly(isoWeekday: reminder.day.isoWeekday, hour: reminder.hour, minute: reminder.minute), deepLink: reminder.deepLink, category: categoryGeneral))
            case .monthly:
                for i in 0..<3 {
                    let base = today.startOfMonth.adding(months: i)
                    let day = LocalDay(year: base.year, month: base.month, day: min(reminder.day.day, base.daysInMonth))
                    if let d = isFuture(day, reminder.hour, reminder.minute) {
                        oneOff.append((d, .init(id: id + "." + day.monthKey, title: title, body: reminder.body, trigger: .once(day: day, hour: reminder.hour, minute: reminder.minute), deepLink: reminder.deepLink, category: categoryGeneral)))
                    }
                }
            }
        }

        // Monthly review: last day of the next three months.
        let monthly = s.notification(.monthlyReview)
        if monthly.enabled {
            for i in 0..<3 {
                let day = today.startOfMonth.adding(months: i).endOfMonth
                if let d = isFuture(day, monthly.hour, monthly.minute) {
                    oneOff.append((d, .init(id: prefix + "review.monthly." + day.monthKey,
                                            title: L("Monatsreview", "Monthly review")(lang),
                                            body: L("Ein Monat liegt hinter dir. Welche Abweichungen von deiner Lebensstrategie erkennst du?",
                                                    "A month lies behind you. Which deviations from your life strategy do you notice?")(lang),
                                            trigger: .once(day: day, hour: monthly.hour, minute: monthly.minute),
                                            deepLink: DeepLink.review(.monthly).url, category: categoryGeneral)))
                }
            }
        }
        // Quarterly review: last day of this and next quarter.
        let quarterly = s.notification(.quarterlyReview)
        if quarterly.enabled {
            for i in 0..<2 {
                let day = today.startOfQuarter.adding(months: 3 * i).endOfQuarter
                if let d = isFuture(day, quarterly.hour, quarterly.minute) {
                    oneOff.append((d, .init(id: prefix + "review.quarterly.\(day.year)-Q\(day.quarter)",
                                            title: L("Quartalsreview", "Quarterly review")(lang),
                                            body: L("Zeit für deine persönliche Strategieüberprüfung: Ist-Zustand, Soll-Zustand, Lücke.",
                                                    "Time for your personal strategy review: current state, target state, gap.")(lang),
                                            trigger: .once(day: day, hour: quarterly.hour, minute: quarterly.minute),
                                            deepLink: DeepLink.review(.quarterly).url, category: categoryGeneral)))
                }
            }
        }
        // Goal deadlines and milestones.
        let deadline = s.notification(.goalDeadline)
        if deadline.enabled {
            let lead = max(0, deadline.daysBefore ?? 3)
            for goal in ctx.goals where !goal.status.isClosed && goal.status != .paused {
                guard let target = goal.targetDay else { continue }
                let notifyDay = target.adding(days: -lead)
                let day = notifyDay < today ? target : notifyDay
                if let d = isFuture(day, deadline.hour, deadline.minute) {
                    let body = day == target
                        ? L("Heute ist das Zieldatum. Wie ist der Stand?", "Today is the target date. Where do you stand?")(lang)
                        : L("Zieldatum in \(lead) Tagen. Was ist der nächste konkrete Schritt?", "Target date in \(lead) days. What is the next concrete step?")(lang)
                    oneOff.append((d, .init(id: prefix + "goal.\(goal.id.uuidString)", title: goal.title, body: body,
                                            trigger: .once(day: day, hour: deadline.hour, minute: deadline.minute),
                                            deepLink: DeepLink.goal(goal.id).url, category: categoryGeneral)))
                }
            }
            let openGoalIDs = Set(ctx.goals.filter { !$0.status.isClosed }.map(\.id))
            for m in ctx.milestones where !m.isDone && openGoalIDs.contains(m.goalID) {
                guard let day = m.targetDay, let d = isFuture(day, deadline.hour, deadline.minute) else { continue }
                oneOff.append((d, .init(id: prefix + "milestone.\(m.id.uuidString)", title: m.title,
                                        body: L("Meilenstein heute fällig.", "Milestone due today.")(lang),
                                        trigger: .once(day: day, hour: deadline.hour, minute: deadline.minute),
                                        deepLink: DeepLink.goal(m.goalID).url, category: categoryGeneral)))
            }
        }
        // Decision reviews.
        let decision = s.notification(.decisionReview)
        if decision.enabled {
            for dec in ctx.decisions where dec.review == nil {
                guard let day = dec.reviewDay else { continue }
                let fireDay = day < today ? today : day
                if let d = isFuture(fireDay, decision.hour, decision.minute) {
                    oneOff.append((d, .init(id: prefix + "decision.\(dec.id.uuidString)", title: dec.title,
                                            body: L("Vergleiche das tatsächliche Ergebnis mit deinen ursprünglichen Erwartungen.",
                                                    "Compare the actual outcome with your original expectations.")(lang),
                                            trigger: .once(day: fireDay, hour: decision.hour, minute: decision.minute),
                                            deepLink: DeepLink.decision(dec.id).url, category: categoryGeneral)))
                }
            }
        }
        // Knowledge reviews: one aggregated notification per day (next 14 days).
        let knowledge = s.notification(.knowledgeReview)
        if knowledge.enabled {
            let dueDays = Dictionary(grouping: ctx.knowledge.compactMap(\.nextReviewDay), by: { $0 < today ? today : $0 })
            for (day, entries) in dueDays where day <= today.adding(days: 14) {
                if let d = isFuture(day, knowledge.hour, knowledge.minute) {
                    oneOff.append((d, .init(id: prefix + "knowledge.\(day.string)",
                                            title: L("Erkenntnisse wiederholen", "Review insights")(lang),
                                            body: L("\(entries.count) Erkenntnis(se) warten auf eine erneute Betrachtung.",
                                                    "\(entries.count) insight(s) are waiting to be revisited.")(lang),
                                            trigger: .once(day: day, hour: knowledge.hour, minute: knowledge.minute),
                                            deepLink: DeepLink.knowledgeReview.url, category: categoryGeneral)))
                }
            }
        }

        var result = Array(repeating.prefix(limit))
        let remaining = max(0, limit - result.count)
        result += oneOff.sorted { $0.date < $1.date }.prefix(remaining).map(\.item)
        // Guarantee unique identifiers.
        var seen = Set<String>()
        return result.filter { seen.insert($0.id).inserted }
    }
}
