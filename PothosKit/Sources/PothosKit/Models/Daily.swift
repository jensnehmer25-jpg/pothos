import Foundation

public struct DailyPriority: Codable, Hashable, Sendable, Identifiable {
    public var id = UUID()
    public var text = ""
    public var isDone = false
    public var goalID: UUID?
    public init(text: String = "", isDone: Bool = false, goalID: UUID? = nil) {
        self.text = text
        self.isDone = isDone
        self.goalID = goalID
    }
}

/// The plan of a day: mission, top-3 priorities and a personal note.
/// Exactly one per local day.
public struct DailyPlan: PothosEntity {
    public static let kind: EntityKind = .dailyPlan
    public var id = UUID()
    public var day = LocalDay.today()
    public var mission = ""
    public var missionTemplateKey: String?
    public var priorities: [DailyPriority] = []
    public var note = ""
    public var updatedAt = Date()
    public init() {}

    public var openPriorities: [DailyPriority] { priorities.filter { !$0.isDone && !$0.text.isBlank } }
}

/// Morning ritual (section 9). One per local day.
public struct MorningCheckIn: PothosEntity {
    public static let kind: EntityKind = .morningCheckIn
    public var id = UUID()
    public var day = LocalDay.today()
    public var createdAt = Date()
    public var updatedAt = Date()
    public var mode: CheckInMode = .short
    /// 1…10
    public var mood: Int?
    /// 1…10
    public var energy: Int?
    /// Character trait trained today.
    public var traitID: UUID?
    /// Answers keyed by `QuestionCatalog.morning` keys.
    public var answers: [String: String] = [:]
    public init() {}
}

/// Evening ritual (section 10). One per local day.
public struct EveningCheckIn: PothosEntity {
    public static let kind: EntityKind = .eveningCheckIn
    public var id = UUID()
    public var day = LocalDay.today()
    public var createdAt = Date()
    public var updatedAt = Date()
    public var mode: CheckInMode = .short
    public var goalsAchieved: TriState?
    public var promisesKept: TriState?
    /// Optional subjective ratings 1…10 keyed by `RatingDimension.rawValue`.
    public var ratings: [String: Int] = [:]
    /// Answers keyed by `QuestionCatalog.evening` keys.
    public var answers: [String: String] = [:]
    public init() {}

    public func rating(_ dimension: RatingDimension) -> Int? { ratings[dimension.rawValue] }
}
