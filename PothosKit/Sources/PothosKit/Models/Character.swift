import Foundation

public struct CharacterTrait: PothosEntity {
    public static let kind: EntityKind = .trait
    public var id = UUID()
    public var key: String?
    public var name = ""
    public var pillar: Pillar = .aurelius
    public var definition = ""
    public var whyImportant = ""
    public var desiredDevelopment = ""
    /// Personal target 1…10 (nil = not defined yet).
    public var targetScore: Int?
    public var practices = ""
    public var indicators = ""
    public var experiences = ""
    public var habitIDs: [UUID] = []
    public var goalIDs: [UUID] = []
    public var sortIndex = 0
    public var isActive = true
    public init() {}
}

/// A subjective self-assessment of a trait (1…10). Not a scientific measurement.
public struct TraitAssessment: PothosEntity {
    public static let kind: EntityKind = .traitAssessment
    public var id = UUID()
    public var traitID = UUID()
    public var day = LocalDay.today()
    public var score = 5
    public var note = ""
    public var createdAt = Date()
    public init() {}
}

public struct Challenge: PothosEntity {
    public static let kind: EntityKind = .challenge
    public var id = UUID()
    public var key: String?
    public var category: ChallengeCategory = .discipline
    public var title = ""
    public var details = ""
    /// Keys of traits this challenge trains.
    public var traitKeys: [String] = []
    public var isCustom = false
    public var isArchived = false
    public init() {}
}

public struct ChallengeLog: PothosEntity {
    public static let kind: EntityKind = .challengeLog
    public var id = UUID()
    public var challengeID = UUID()
    public var day = LocalDay.today()
    public var status: ChallengeStatus = .accepted
    public var reflection = ""
    public var updatedAt = Date()
    public init() {}
}
