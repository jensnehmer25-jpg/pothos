import Foundation

/// The user's profile (singleton).
public struct UserProfile: PothosEntity {
    public static let kind: EntityKind = .profile
    public var id = UUID()
    public var name = ""
    public var birthDate: LocalDay?
    public var currentPosition = ""
    public var organization = ""
    public var careerAspiration = ""
    public var interests: [String] = []
    /// Personal motto shown on the dashboard.
    public var motto = ""
    /// Free context notes ("Wer bin ich heute" summary etc.).
    public var context = ""
    /// Career profile answers keyed by `QuestionCatalog.career` keys.
    public var careerAnswers: [String: String] = [:]
    public var onboardingCompleted = false
    public var onboardingStep = 0
    public var createdAt = Date()
    public var updatedAt = Date()
    public init() {}

    public var firstName: String {
        name.split(separator: " ").first.map(String.init) ?? name
    }
}

/// A versioned snapshot of the identity questions (onboarding 5.1).
/// The newest snapshot is the current identity; older ones form the history.
public struct IdentitySnapshot: PothosEntity {
    public static let kind: EntityKind = .identitySnapshot
    public var id = UUID()
    public var answers: [String: String] = [:]
    public var createdAt = Date()
    public var day = LocalDay.today()
    public var note = ""
    public init() {}
}

public struct PersonalValue: PothosEntity {
    public static let kind: EntityKind = .personalValue
    public var id = UUID()
    public var name = ""
    /// What this value means to me.
    public var meaning = ""
    /// Lower rank = more important. Only selected values are ranked.
    public var rank = 0
    public var isSelected = false
    public var isCustom = false
    public var createdAt = Date()
    public var updatedAt = Date()
    public var history: [ChangeEntry] = []
    public init() {}
}

public struct Manifesto: PothosEntity {
    public static let kind: EntityKind = .manifesto
    public var id = UUID()
    public var text = ""
    public var showOnDashboard = true
    public var updatedAt = Date()
    public var versions: [TextVersion] = []
    public init() {}
}

// MARK: - Settings

public enum NotificationKind: String, Codable, Sendable, LabeledEnum {
    case morning, evening, reading, weeklyReview, monthlyReview, quarterlyReview, annualReview
    case goalDeadline, decisionReview, knowledgeReview

    public var localized: L {
        switch self {
        case .morning: return L("Morgenritual", "Morning ritual")
        case .evening: return L("Abendritual", "Evening ritual")
        case .reading: return L("Lese-Erinnerung", "Reading reminder")
        case .weeklyReview: return L("Wochenreview", "Weekly review")
        case .monthlyReview: return L("Monatsreview", "Monthly review")
        case .quarterlyReview: return L("Quartalsreview", "Quarterly review")
        case .annualReview: return L("Jahresreview", "Annual review")
        case .goalDeadline: return L("Ziel-Fristen & Meilensteine", "Goal deadlines & milestones")
        case .decisionReview: return L("Entscheidungs-Review", "Decision review")
        case .knowledgeReview: return L("Wissens-Wiederholung", "Knowledge review")
        }
    }

    /// Default schedule per spec (section 24.1).
    public var defaultSetting: NotificationSetting {
        switch self {
        case .morning: return NotificationSetting(enabled: true, hour: 7, minute: 0)
        case .evening: return NotificationSetting(enabled: true, hour: 21, minute: 0)
        case .reading: return NotificationSetting(enabled: false, hour: 19, minute: 30)
        case .weeklyReview: return NotificationSetting(enabled: true, hour: 18, minute: 0, weekday: 7)
        case .monthlyReview: return NotificationSetting(enabled: true, hour: 18, minute: 0)
        case .quarterlyReview: return NotificationSetting(enabled: true, hour: 18, minute: 0)
        case .annualReview: return NotificationSetting(enabled: true, hour: 17, minute: 0)
        case .goalDeadline: return NotificationSetting(enabled: true, hour: 8, minute: 0, daysBefore: 3)
        case .decisionReview: return NotificationSetting(enabled: true, hour: 8, minute: 30)
        case .knowledgeReview: return NotificationSetting(enabled: false, hour: 12, minute: 30)
        }
    }

    /// Whether the user can choose a weekday (weekly review).
    public var hasWeekday: Bool { self == .weeklyReview }
    public var hasLeadTime: Bool { self == .goalDeadline }
}

public struct NotificationSetting: Codable, Hashable, Sendable {
    public var enabled: Bool
    public var hour: Int
    public var minute: Int
    /// ISO weekday 1 = Monday … 7 = Sunday (weekly notifications).
    public var weekday: Int?
    /// Lead time in days (goal deadlines).
    public var daysBefore: Int?

    public init(enabled: Bool, hour: Int, minute: Int, weekday: Int? = nil, daysBefore: Int? = nil) {
        self.enabled = enabled
        self.hour = hour
        self.minute = minute
        self.weekday = weekday
        self.daysBefore = daysBefore
    }
}

/// Weights of the PÓTHOS Activity Index (percent, any positive numbers).
public struct ActivityWeights: Codable, Hashable, Sendable {
    public var habits: Double = 30
    public var goals: Double = 25
    public var education: Double = 20
    public var reflection: Double = 15
    public var character: Double = 10
    public init() {}
}

/// Weights of the optional goal priority scoring (section 7.3).
public struct PriorityWeights: Codable, Hashable, Sendable {
    public var strategicRelevance: Double = 3
    public var longTermBenefit: Double = 3
    public var personalImportance: Double = 2
    public var urgency: Double = 2
    public var crossAreaImpact: Double = 1
    public var feasibility: Double = 1
    public var effort: Double = 1
    public init() {}
}

public struct AppSettings: PothosEntity {
    public static let kind: EntityKind = .settings
    public var id = UUID()
    public var language: AppLanguage = .de
    public var appearance: Appearance = .dark
    /// Keyed by `NotificationKind.rawValue`.
    public var notifications: [String: NotificationSetting] = [:]
    public var notificationsExplained = false

    public var showManifestoOnDashboard = true
    public var showImpulse = true
    public var activityIndexEnabled = true
    public var activityWeights = ActivityWeights()
    public var priorityScoringEnabled = true
    public var priorityWeights = PriorityWeights()
    public var maxHighPriorityGoals = 5

    public var readingGoalPerYear = 24
    public var dailyReadingMinutes = 30
    public var challengeFrequency: ChallengeFrequency = .daily
    public var mentorEnabled = true
    public var bookSearchEnabled = true
    public var defaultCheckInMode: CheckInMode = .short
    /// ISO weekday the week starts on (1 = Monday).
    public var firstWeekday = 1

    public var appLockEnabled = false
    public var financeLockEnabled = true
    /// Minutes in background before the app locks again (0 = immediately).
    public var autoLockMinutes = 1
    public var privacyShieldEnabled = true

    public var currencyCode = "EUR"
    public var annualExpenses: Double = 0
    public var safeWithdrawalRate: Double = 0.035
    public var healthKitEnabled = false

    public var autoBackupEnabled = true
    public var lastBackupAt: Date?
    public var lastAutoBackupAt: Date?
    /// IDs of records created by the optional sample data import.
    public var sampleRecordIDs: [UUID] = []
    public var updatedAt = Date()
    public init() {}

    public func notification(_ kind: NotificationKind) -> NotificationSetting {
        notifications[kind.rawValue] ?? kind.defaultSetting
    }

    public mutating func setNotification(_ kind: NotificationKind, _ setting: NotificationSetting) {
        notifications[kind.rawValue] = setting
    }
}
