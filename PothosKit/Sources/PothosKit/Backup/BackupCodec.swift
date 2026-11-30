import Foundation

/// Versioned, self-describing JSON backup format (see BACKUP.md).
public struct BackupEnvelope: Codable, Sendable {
    public static let formatIdentifier = "pothos.backup"

    public var format: String
    /// Payload schema version (`PothosSchema.currentVersion` at export time).
    public var schemaVersion: Int
    public var createdAt: Date
    public var appVersion: String
    public var recordCount: Int
    public var records: [BackupRecord]
    /// Media files (book covers, journal images), base64 encoded.
    public var media: [BackupMedia]
}

public struct BackupRecord: Codable, Sendable {
    public var kind: String
    public var id: UUID
    public var updatedAt: Date
    public var data: JSONValue
}

public struct BackupMedia: Codable, Sendable {
    public var name: String
    public var base64: String
}

public enum BackupError: Error, LocalizedError, Equatable {
    case notABackup
    case newerSchema(Int)
    case corrupt(String)

    public var errorDescription: String? {
        switch self {
        case .notABackup:
            return L("Die Datei ist kein PÓTHOS-Backup.", "The file is not a PÓTHOS backup.").text
        case .newerSchema(let v):
            return L("Das Backup stammt aus einer neueren App-Version (Schema \(v)). Bitte aktualisiere die App.",
                     "The backup was created by a newer app version (schema \(v)). Please update the app.").text
        case .corrupt(let reason):
            return L("Das Backup ist beschädigt: \(reason)", "The backup is corrupt: \(reason)").text
        }
    }
}

public struct BackupValidationReport: Sendable {
    public var schemaVersion: Int
    public var createdAt: Date
    public var appVersion: String
    public var counts: [EntityKind: Int] = [:]
    public var invalid: [(kind: String, id: UUID, reason: String)] = []
    public var unknownKinds: [String: Int] = [:]
    public var mediaCount = 0
    public var validRecords: [StoredRecord] = []

    public var totalValid: Int { validRecords.count }
    public var isUsable: Bool { !validRecords.isEmpty || (invalid.isEmpty && unknownKinds.isEmpty) }
}

public enum BackupCodec {

    /// Creates a full backup from store records and media files.
    public static func makeBackup(records: [StoredRecord], media: [String: Data], appVersion: String, now: Date = Date()) throws -> Data {
        let decoder = PothosCoding.makeDecoder()
        var out: [BackupRecord] = []
        out.reserveCapacity(records.count)
        for r in records.sorted(by: { ($0.kind, $0.id.uuidString) < ($1.kind, $1.id.uuidString) }) {
            var value = try decoder.decode(JSONValue.self, from: r.payload)
            if r.schemaVersion < PothosSchema.currentVersion {
                value = try SchemaMigrator.migrate(kind: r.kind, payload: value, from: r.schemaVersion)
            }
            out.append(BackupRecord(kind: r.kind, id: r.id, updatedAt: r.updatedAt, data: value))
        }
        let envelope = BackupEnvelope(format: BackupEnvelope.formatIdentifier, schemaVersion: PothosSchema.currentVersion,
                                      createdAt: now, appVersion: appVersion, recordCount: out.count, records: out,
                                      media: media.keys.sorted().map { BackupMedia(name: $0, base64: media[$0]!.base64EncodedString()) })
        return try PothosCoding.makeEncoder(pretty: true).encode(envelope)
    }

    /// Reads and migrates a backup. Throws for files that are not backups.
    public static func read(_ data: Data) throws -> BackupEnvelope {
        let decoder = PothosCoding.makeDecoder()
        let envelope: BackupEnvelope
        do {
            envelope = try decoder.decode(BackupEnvelope.self, from: data)
        } catch {
            if let json = try? decoder.decode(JSONValue.self, from: data), json["format"]?.stringValue == BackupEnvelope.formatIdentifier {
                throw BackupError.corrupt(String(describing: error))
            }
            throw BackupError.notABackup
        }
        guard envelope.format == BackupEnvelope.formatIdentifier else { throw BackupError.notABackup }
        guard envelope.schemaVersion <= PothosSchema.currentVersion else { throw BackupError.newerSchema(envelope.schemaVersion) }
        guard envelope.schemaVersion < PothosSchema.currentVersion else { return envelope }
        var migrated = envelope
        migrated.records = try envelope.records.map { r in
            var copy = r
            copy.data = try SchemaMigrator.migrate(kind: r.kind, payload: r.data, from: envelope.schemaVersion)
            return copy
        }
        migrated.schemaVersion = PothosSchema.currentVersion
        return migrated
    }

    /// Validates every record by decoding it into its entity type.
    public static func validate(_ envelope: BackupEnvelope) -> BackupValidationReport {
        var report = BackupValidationReport(schemaVersion: envelope.schemaVersion, createdAt: envelope.createdAt, appVersion: envelope.appVersion)
        report.mediaCount = envelope.media.count
        let encoder = PothosCoding.makeEncoder()
        let decoder = PothosCoding.makeDecoder()
        var seen = Set<UUID>()
        for r in envelope.records {
            guard let kind = EntityKind(rawValue: r.kind) else {
                report.unknownKinds[r.kind, default: 0] += 1
                continue
            }
            guard seen.insert(r.id).inserted else {
                report.invalid.append((r.kind, r.id, "duplicate id"))
                continue
            }
            do {
                let payload = try encoder.encode(r.data)
                try EntityDecoder.validate(kind: kind, payload: payload, decoder: decoder)
                report.validRecords.append(StoredRecord(id: r.id, kind: r.kind, schemaVersion: PothosSchema.currentVersion,
                                                        updatedAt: r.updatedAt, payload: payload))
                report.counts[kind, default: 0] += 1
            } catch {
                report.invalid.append((r.kind, r.id, String(describing: error)))
            }
        }
        return report
    }

    public static func media(of envelope: BackupEnvelope) -> [String: Data] {
        var result: [String: Data] = [:]
        for m in envelope.media {
            // Only plain file names – never paths (prevents writing outside the media folder).
            guard !m.name.isEmpty, !m.name.contains("/"), !m.name.contains(".."),
                  let data = Data(base64Encoded: m.base64) else { continue }
            result[m.name] = data
        }
        return result
    }

    public static func suggestedFileName(now: Date = Date(), calendar: Calendar = .current) -> String {
        let day = LocalDay(now, calendar: calendar)
        let c = calendar.dateComponents([.hour, .minute], from: now)
        return "pothos-backup-\(day.string)-\(LocalDay.pad(c.hour ?? 0, 2))\(LocalDay.pad(c.minute ?? 0, 2)).json"
    }
}

/// Decodes a payload into the entity type for its kind (validation).
public enum EntityDecoder {
    public static func validate(kind: EntityKind, payload: Data, decoder: JSONDecoder) throws {
        switch kind {
        case .settings: _ = try decoder.decode(AppSettings.self, from: payload)
        case .profile: _ = try decoder.decode(UserProfile.self, from: payload)
        case .identitySnapshot: _ = try decoder.decode(IdentitySnapshot.self, from: payload)
        case .personalValue: _ = try decoder.decode(PersonalValue.self, from: payload)
        case .manifesto: _ = try decoder.decode(Manifesto.self, from: payload)
        case .lifeArea: _ = try decoder.decode(LifeArea.self, from: payload)
        case .horizon: _ = try decoder.decode(Horizon.self, from: payload)
        case .vision: _ = try decoder.decode(VisionEntry.self, from: payload)
        case .goal: _ = try decoder.decode(Goal.self, from: payload)
        case .milestone: _ = try decoder.decode(Milestone.self, from: payload)
        case .actionItem: _ = try decoder.decode(ActionItem.self, from: payload)
        case .habit: _ = try decoder.decode(Habit.self, from: payload)
        case .habitLog: _ = try decoder.decode(HabitLog.self, from: payload)
        case .pausePeriod: _ = try decoder.decode(PausePeriod.self, from: payload)
        case .dailyPlan: _ = try decoder.decode(DailyPlan.self, from: payload)
        case .morningCheckIn: _ = try decoder.decode(MorningCheckIn.self, from: payload)
        case .eveningCheckIn: _ = try decoder.decode(EveningCheckIn.self, from: payload)
        case .trait: _ = try decoder.decode(CharacterTrait.self, from: payload)
        case .traitAssessment: _ = try decoder.decode(TraitAssessment.self, from: payload)
        case .challenge: _ = try decoder.decode(Challenge.self, from: payload)
        case .challengeLog: _ = try decoder.decode(ChallengeLog.self, from: payload)
        case .book: _ = try decoder.decode(Book.self, from: payload)
        case .bookNote: _ = try decoder.decode(BookNote.self, from: payload)
        case .readingSession: _ = try decoder.decode(ReadingSession.self, from: payload)
        case .knowledge: _ = try decoder.decode(KnowledgeEntry.self, from: payload)
        case .journal: _ = try decoder.decode(JournalEntry.self, from: payload)
        case .review: _ = try decoder.decode(Review.self, from: payload)
        case .decision: _ = try decoder.decode(StrategicDecision.self, from: payload)
        case .achievement: _ = try decoder.decode(Achievement.self, from: payload)
        case .competency: _ = try decoder.decode(Competency.self, from: payload)
        case .credential: _ = try decoder.decode(Credential.self, from: payload)
        case .financialGoal: _ = try decoder.decode(FinancialGoal.self, from: payload)
        case .financialSnapshot: _ = try decoder.decode(FinancialSnapshot.self, from: payload)
        case .workout: _ = try decoder.decode(Workout.self, from: payload)
        case .bodyLog: _ = try decoder.decode(BodyLog.self, from: payload)
        case .programme: _ = try decoder.decode(TransformationProgramme.self, from: payload)
        case .reminder: _ = try decoder.decode(Reminder.self, from: payload)
        }
    }
}
