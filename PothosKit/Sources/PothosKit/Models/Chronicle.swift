import Foundation

public struct JournalEntry: PothosEntity {
    public static let kind: EntityKind = .journal
    public var id = UUID()
    public var kind: JournalKind = .free
    public var title = ""
    public var body = ""
    public var day = LocalDay.today()
    public var tags: [String] = []
    public var isFavorite = false
    public var goalIDs: [UUID] = []
    public var bookIDs: [UUID] = []
    /// File names of attached images in the media folder.
    public var imageFiles: [String] = []
    public var createdAt = Date()
    public var updatedAt = Date()
    public init() {}
}

/// Weekly / monthly / quarterly / annual review. One per kind and period.
public struct Review: PothosEntity {
    public static let kind: EntityKind = .review
    public var id = UUID()
    public var kind: ReviewKind = .weekly
    public var periodStart = LocalDay.today()
    public var periodEnd = LocalDay.today()
    /// Answers keyed by the review's question keys.
    public var answers: [String: String] = [:]
    /// Priorities for the next period (3–5).
    public var priorities: [String] = []
    /// Snapshot of aggregated statistics at completion time.
    public var stats: [String: String] = [:]
    public var createdAt = Date()
    public var completedAt: Date?
    public var updatedAt = Date()
    public init() {}

    public var period: DayRange { DayRange(start: periodStart, end: periodEnd) }
}

public struct DecisionOption: Codable, Hashable, Sendable, Identifiable {
    public var id = UUID()
    public var title = ""
    public var pros = ""
    public var cons = ""
    /// Score per criterion (criterion id string → 1…10).
    public var scores: [String: Int] = [:]
    public init(title: String = "") { self.title = title }
}

public struct DecisionCriterion: Codable, Hashable, Sendable, Identifiable {
    public var id = UUID()
    public var name = ""
    /// 1…5
    public var weight = 3
    public init(name: String = "", weight: Int = 3) {
        self.name = name
        self.weight = weight
    }
}

public struct DecisionReview: Codable, Hashable, Sendable {
    public var day = LocalDay.today()
    public var actualOutcome = ""
    /// Quality of the decision process (1…10) – independent of the outcome.
    public var processQuality = 5
    /// Quality of the outcome (1…10).
    public var outcomeQuality = 5
    public var expectationMatched: TriState?
    public var lessons = ""
    public var biases = ""
    public init() {}
}

public struct StrategicDecision: PothosEntity {
    public static let kind: EntityKind = .decision
    public var id = UUID()
    public var title = ""
    public var day = LocalDay.today()
    public var status: DecisionStatus = .open
    /// Text fields keyed by `QuestionCatalog.decision` keys.
    public var answers: [String: String] = [:]
    public var options: [DecisionOption] = []
    public var criteria: [DecisionCriterion] = []
    public var chosenOptionID: UUID?
    /// Personal estimate of success probability (0…100).
    public var probability: Int?
    public var reversibility: Reversibility = .unclear
    public var reviewDay: LocalDay?
    public var review: DecisionReview?
    public var goalIDs: [UUID] = []
    public var tags: [String] = []
    public var createdAt = Date()
    public var updatedAt = Date()
    public init() {}

    /// Weighted matrix score per option (0…100), nil if no scores entered.
    public func matrixScore(for option: DecisionOption) -> Double? {
        let totalWeight = criteria.reduce(0) { $0 + max(0, $1.weight) }
        guard totalWeight > 0 else { return nil }
        var sum = 0.0
        var any = false
        for c in criteria {
            if let s = option.scores[c.id.uuidString] {
                sum += Double(c.weight) * Double(s.clamped(0, 10))
                any = true
            }
        }
        return any ? sum / Double(totalWeight * 10) * 100 : nil
    }
}
