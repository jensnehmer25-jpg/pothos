import Foundation

/// A life area (Charakter, Karriere, …). Editable, extendable and weightable.
public struct LifeArea: PothosEntity {
    public static let kind: EntityKind = .lifeArea
    public var id = UUID()
    /// Stable key for seeded areas (nil for custom ones).
    public var key: String?
    public var name = ""
    public var details = ""
    public var symbol = "circle"
    /// Personal importance 1…5.
    public var weight = 3
    public var sortIndex = 0
    public var isArchived = false
    public init() {}
}

/// A planning horizon (Lebensvision, 10 Jahre, Quartal, …). Extendable.
public struct Horizon: PothosEntity {
    public static let kind: EntityKind = .horizon
    public var id = UUID()
    public var key: String?
    public var name = ""
    /// Approximate length in days (nil = lifelong vision).
    public var daysAhead: Int?
    public var sortIndex = 0
    public var isArchived = false
    public init() {}

    public var yearsAhead: Double? { daysAhead.map { Double($0) / 365.25 } }

    /// True for horizons of at least three years.
    public var isLongTerm: Bool { (daysAhead ?? Int.max) >= 1000 }
}

/// Future-self description for a horizon (or the current self if `horizonID` is nil).
public struct VisionEntry: PothosEntity {
    public static let kind: EntityKind = .vision
    public var id = UUID()
    /// nil = "Current Self".
    public var horizonID: UUID?
    public var statement = ""
    /// Answers keyed by `QuestionCatalog.futureSelf` keys.
    public var answers: [String: String] = [:]
    /// Vision text per life area (key = LifeArea id string).
    public var areaVisions: [String: String] = [:]
    public var updatedAt = Date()
    public var versions: [TextVersion] = []
    public init() {}
}

/// Optional scoring inputs for prioritisation (1…5 each).
public struct GoalScores: Codable, Hashable, Sendable {
    public var longTermBenefit = 3
    public var personalImportance = 3
    public var urgency = 3
    public var crossAreaImpact = 3
    public var feasibility = 3
    public init() {}
}

public struct Goal: PothosEntity {
    public static let kind: EntityKind = .goal
    public var id = UUID()
    public var title = ""
    public var details = ""
    public var motivation = ""
    public var lifeAreaID: UUID?
    public var pillars: [Pillar] = []
    public var horizonID: UUID?
    public var type: GoalType = .qualitative
    public var startDay: LocalDay?
    public var targetDay: LocalDay?
    /// 1 (low) … 5 (critical)
    public var priority = 3
    /// 1 … 5
    public var strategicRelevance = 3
    /// Estimated effort 1 (small) … 5 (very large)
    public var effort = 3
    public var scores = GoalScores()
    public var successCriterion = ""
    public var baselineValue: Double?
    public var targetValue: Double?
    public var currentValue: Double?
    public var unit = ""
    /// Manual progress 0…1 for qualitative goals.
    public var manualProgress: Double = 0
    public var status: GoalStatus = .active
    public var parentID: UUID?
    /// Goals this goal depends on.
    public var dependsOnIDs: [UUID] = []
    public var risks = ""
    public var obstacles = ""
    public var notes = ""
    public var nextAction = ""
    public var habitIDs: [UUID] = []
    public var bookIDs: [UUID] = []
    public var traitIDs: [UUID] = []
    public var sortIndex: Double = 0
    public var createdAt = Date()
    public var updatedAt = Date()
    public var completedAt: Date?
    public var lastReviewedAt: Date?
    public var history: [ChangeEntry] = []
    public init() {}

    public var hasNumericTarget: Bool { targetValue != nil }
    public var hasNextAction: Bool { !nextAction.isBlank }
}

public struct Milestone: PothosEntity {
    public static let kind: EntityKind = .milestone
    public var id = UUID()
    public var goalID: UUID = UUID()
    public var title = ""
    public var targetDay: LocalDay?
    public var isDone = false
    public var doneDay: LocalDay?
    public var notes = ""
    public var sortIndex = 0
    public init() {}
}

/// A concrete task ("Aufgabe"), optionally linked to a goal or knowledge entry.
public struct ActionItem: PothosEntity {
    public static let kind: EntityKind = .actionItem
    public var id = UUID()
    public var title = ""
    public var notes = ""
    public var goalID: UUID?
    public var knowledgeID: UUID?
    public var bookID: UUID?
    public var dueDay: LocalDay?
    public var isDone = false
    public var doneAt: Date?
    public var createdAt = Date()
    public init() {}
}
