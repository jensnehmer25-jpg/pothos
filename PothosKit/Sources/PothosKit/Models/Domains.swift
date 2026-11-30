import Foundation

// MARK: - Career

public struct Achievement: PothosEntity {
    public static let kind: EntityKind = .achievement
    public var id = UUID()
    public var title = ""
    public var details = ""
    public var category: AchievementCategory = .project
    public var day = LocalDay.today()
    public var impact = ""
    public var evidence = ""
    public var lifeAreaID: UUID?
    public var competencyIDs: [UUID] = []
    public var createdAt = Date()
    public init() {}
}

public struct LevelChange: Codable, Hashable, Sendable, Identifiable {
    public var id = UUID()
    public var day: LocalDay
    public var level: Int
    public init(day: LocalDay, level: Int) {
        self.day = day
        self.level = level
    }
}

/// Competency matrix entry. Levels 1…5; 0 = not assessed yet.
public struct Competency: PothosEntity {
    public static let kind: EntityKind = .competency
    public var id = UUID()
    public var key: String?
    public var name = ""
    public var category = ""
    public var currentLevel = 0
    public var targetLevel = 0
    public var evidence = ""
    public var measures = ""
    public var literature = ""
    public var applications = ""
    public var bookIDs: [UUID] = []
    public var history: [LevelChange] = []
    public var sortIndex = 0
    public init() {}
}

public struct Credential: PothosEntity {
    public static let kind: EntityKind = .credential
    public var id = UUID()
    public var title = ""
    public var kind: CredentialKind = .certification
    public var state: ProgressState = .planned
    public var provider = ""
    public var day: LocalDay?
    public var notes = ""
    public init() {}
}

// MARK: - Finance (manual data only)

public struct FinancialGoal: PothosEntity {
    public static let kind: EntityKind = .financialGoal
    public var id = UUID()
    public var title = ""
    public var kind: FinancialGoalKind = .netWorth
    public var targetAmount: Double = 0
    public var currentAmount: Double = 0
    public var monthlyContribution: Double = 0
    public var targetDay: LocalDay?
    public var notes = ""
    public var isAchieved = false
    public var sortIndex = 0
    public var createdAt = Date()
    public init() {}

    public var progress: Double {
        guard targetAmount > 0 else { return 0 }
        return (currentAmount / targetAmount).clamped(0, 1)
    }
}

public struct FinancialSnapshot: PothosEntity {
    public static let kind: EntityKind = .financialSnapshot
    public var id = UUID()
    public var day = LocalDay.today()
    public var cash: Double = 0
    public var investments: Double = 0
    public var otherAssets: Double = 0
    public var liabilities: Double = 0
    public var monthlyExpenses: Double?
    public var note = ""
    public init() {}

    public var netWorth: Double { cash + investments + otherAssets - liabilities }
}

// MARK: - Physical development (no medical interpretation)

public struct Workout: PothosEntity {
    public static let kind: EntityKind = .workout
    public var id = UUID()
    public var day = LocalDay.today()
    public var kind: WorkoutKind = .strength
    public var minutes = 0
    public var distanceKm: Double?
    /// 1…10 perceived intensity
    public var intensity: Int?
    public var note = ""
    /// "manual" or "health"
    public var source = "manual"
    /// External identifier (HealthKit UUID) for de-duplication.
    public var externalID: String?
    public init() {}
}

public struct BodyLog: PothosEntity {
    public static let kind: EntityKind = .bodyLog
    public var id = UUID()
    public var day = LocalDay.today()
    public var weightKg: Double?
    public var sleepHours: Double?
    /// 1…10 subjective recovery
    public var recovery: Int?
    /// 1…10 subjective energy
    public var energy: Int?
    public var note = ""
    public var source = "manual"
    public init() {}
}

// MARK: - 90-day programme

public struct TransformationProgramme: PothosEntity {
    public static let kind: EntityKind = .programme
    public var id = UUID()
    public var startDay = LocalDay.today()
    public var status: ProgrammeStatus = .active
    public var pauseStartDay: LocalDay?
    /// Total paused days from finished pauses.
    public var pausedDays = 0
    public var completedTaskKeys: [String] = []
    /// Weekly reflections keyed by week number string.
    public var weeklyNotes: [String: String] = [:]
    /// Final 90-day reflection keyed by `QuestionCatalog.programmeFinal` keys.
    public var finalReflection: [String: String] = [:]
    public var createdAt = Date()
    public var updatedAt = Date()
    public init() {}
}

// MARK: - Custom reminders

public struct Reminder: PothosEntity {
    public static let kind: EntityKind = .reminder
    public var id = UUID()
    public var title = ""
    public var body = ""
    public var hour = 9
    public var minute = 0
    public var repeatRule: ReminderRepeat = .once
    /// Day for `.once`; anchor day otherwise (weekday / day-of-month derived from it).
    public var day = LocalDay.today()
    public var isEnabled = true
    public var deepLink = "pothos://today"
    public init() {}
}
