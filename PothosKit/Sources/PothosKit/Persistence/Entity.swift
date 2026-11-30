import Foundation

/// Every persisted kind of data. The raw value is the stable identifier used
/// in the database and in backups – never rename a case.
public enum EntityKind: String, Codable, CaseIterable, Sendable {
    case settings, profile, identitySnapshot, personalValue, manifesto
    case lifeArea, horizon, vision, goal, milestone, actionItem
    case habit, habitLog, pausePeriod
    case dailyPlan, morningCheckIn, eveningCheckIn
    case trait, traitAssessment, challenge, challengeLog
    case book, bookNote, readingSession, knowledge
    case journal, review, decision
    case achievement, competency, credential
    case financialGoal, financialSnapshot, workout, bodyLog
    case programme, reminder
}

/// A persisted domain value. All entities are plain `Codable` value types; the
/// persistence layer stores them as JSON documents keyed by `id`.
public protocol PothosEntity: Codable, Identifiable, Hashable, Sendable where ID == UUID {
    static var kind: EntityKind { get }
    var id: UUID { get set }
}

/// A raw persisted document as stored by a `PersistenceBackend`.
public struct StoredRecord: Hashable, Sendable {
    public var id: UUID
    public var kind: String
    public var schemaVersion: Int
    public var updatedAt: Date
    public var payload: Data

    public init(id: UUID, kind: String, schemaVersion: Int, updatedAt: Date, payload: Data) {
        self.id = id
        self.kind = kind
        self.schemaVersion = schemaVersion
        self.updatedAt = updatedAt
        self.payload = payload
    }
}

/// Current version of the entity payload schema. Increase when a payload
/// changes incompatibly and register a migration in `SchemaMigrator`.
public enum PothosSchema {
    public static let currentVersion = 1
}

/// Per-record JSON migrations. Each step migrates a payload from version `n`
/// to `n + 1`. Used both for the local database and for imported backups.
public enum SchemaMigrator {
    public typealias Step = @Sendable (_ kind: String, _ payload: inout JSONValue) throws -> Void

    /// Registered steps keyed by the version they migrate *from*.
    /// Version 1 is the initial schema; no steps are needed yet.
    nonisolated(unsafe) public static var steps: [Int: Step] = [:]

    /// Migrates `payload` from `version` to `PothosSchema.currentVersion`.
    public static func migrate(kind: String, payload: JSONValue, from version: Int,
                               to target: Int = PothosSchema.currentVersion) throws -> JSONValue {
        var value = payload
        var v = version
        while v < target {
            if let step = steps[v] { try step(kind, &value) }
            v += 1
        }
        return value
    }

    public static func migrate(record: StoredRecord) throws -> StoredRecord {
        guard record.schemaVersion < PothosSchema.currentVersion else { return record }
        let decoder = PothosCoding.makeDecoder()
        let json = try decoder.decode(JSONValue.self, from: record.payload)
        let migrated = try migrate(kind: record.kind, payload: json, from: record.schemaVersion)
        var copy = record
        copy.payload = try PothosCoding.makeEncoder().encode(migrated)
        copy.schemaVersion = PothosSchema.currentVersion
        return copy
    }
}

/// A recorded change of a tracked field (goal history, etc.).
public struct ChangeEntry: Codable, Hashable, Sendable, Identifiable {
    public var id = UUID()
    public var date: Date
    public var field: String
    public var oldValue: String
    public var newValue: String

    public init(date: Date, field: String, oldValue: String, newValue: String) {
        self.date = date
        self.field = field
        self.oldValue = oldValue
        self.newValue = newValue
    }
}

/// A previous version of a text (manifesto, vision statement …).
public struct TextVersion: Codable, Hashable, Sendable, Identifiable {
    public var id = UUID()
    public var date: Date
    public var text: String

    public init(date: Date, text: String) {
        self.date = date
        self.text = text
    }
}
