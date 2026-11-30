import Foundation
import Observation

// MARK: - Entity collection

@MainActor
protocol AnyEntityCollection: AnyObject {
    var entityKind: EntityKind { get }
    var itemCount: Int { get }
    /// Decodes records into items, returns records that could not be decoded.
    func load(_ records: [StoredRecord], decoder: JSONDecoder) -> [StoredRecord]
    func insert(record: StoredRecord, decoder: JSONDecoder) throws
    func encodedRecords(encoder: JSONEncoder) throws -> [StoredRecord]
    func removeAllItems()
    func record(for id: UUID, encoder: JSONEncoder) throws -> StoredRecord?
    func removeItem(id: UUID)
    func ids() -> [UUID]
}

/// An observable, in-memory collection of one entity type.
/// SwiftUI views observe `items`; all mutations go through `PothosStore`.
@MainActor
@Observable
public final class EntityCollection<T: PothosEntity>: AnyEntityCollection {
    public private(set) var items: [T] = []
    @ObservationIgnored private var index: [UUID: Int] = [:]
    @ObservationIgnored private var cache: [String: Any] = [:]
    /// Record-level modification dates (used for merge imports).
    @ObservationIgnored var updatedAt: [UUID: Date] = [:]

    public init() {}

    var entityKind: EntityKind { T.kind }
    var itemCount: Int { items.count }

    public func item(_ id: UUID?) -> T? {
        let list = items
        guard let id, let i = index[id], i < list.count else { return nil }
        return list[i]
    }

    public func contains(_ id: UUID) -> Bool { item(id) != nil }

    /// Memoised derived value; invalidated whenever the collection changes.
    public func cached<V>(_ key: String, _ build: ([T]) -> V) -> V {
        let list = items
        if let value = cache[key] as? V { return value }
        let value = build(list)
        cache[key] = value
        return value
    }

    // MARK: Internal mutation

    /// Returns false if nothing changed.
    @discardableResult
    func set(_ item: T, at date: Date) -> Bool {
        if let i = index[item.id] {
            if items[i] == item { return false }
            items[i] = item
        } else {
            index[item.id] = items.count
            items.append(item)
        }
        updatedAt[item.id] = date
        cache.removeAll()
        return true
    }

    func remove(_ id: UUID) -> T? {
        guard let i = index[id] else { return nil }
        let removed = items.remove(at: i)
        rebuildIndex()
        updatedAt[id] = nil
        cache.removeAll()
        return removed
    }

    func replaceAll(_ newItems: [T], dates: [UUID: Date]) {
        items = newItems
        updatedAt = dates
        rebuildIndex()
        cache.removeAll()
    }

    private func rebuildIndex() {
        index = [:]
        for (i, item) in items.enumerated() { index[item.id] = i }
    }

    // MARK: AnyEntityCollection

    func load(_ records: [StoredRecord], decoder: JSONDecoder) -> [StoredRecord] {
        var decoded: [T] = []
        var dates: [UUID: Date] = [:]
        var failed: [StoredRecord] = []
        for r in records {
            do {
                var item = try decoder.decode(T.self, from: r.payload)
                item.id = r.id
                decoded.append(item)
                dates[r.id] = r.updatedAt
            } catch {
                failed.append(r)
            }
        }
        replaceAll(decoded, dates: dates)
        return failed
    }

    func insert(record: StoredRecord, decoder: JSONDecoder) throws {
        var item = try decoder.decode(T.self, from: record.payload)
        item.id = record.id
        set(item, at: record.updatedAt)
    }

    func encodedRecords(encoder: JSONEncoder) throws -> [StoredRecord] {
        try items.map { item in
            StoredRecord(id: item.id, kind: T.kind.rawValue, schemaVersion: PothosSchema.currentVersion,
                         updatedAt: updatedAt[item.id] ?? Date(), payload: try encoder.encode(item))
        }
    }

    func record(for id: UUID, encoder: JSONEncoder) throws -> StoredRecord? {
        guard let item = item(id) else { return nil }
        return StoredRecord(id: id, kind: T.kind.rawValue, schemaVersion: PothosSchema.currentVersion,
                            updatedAt: updatedAt[id] ?? Date(), payload: try encoder.encode(item))
    }

    func removeAllItems() { replaceAll([], dates: [:]) }
    func removeItem(id: UUID) { _ = remove(id) }
    func ids() -> [UUID] { items.map(\.id) }
}

// MARK: - Store

/// A deletion that can be undone (section 25.4 "Rückgängig").
public struct UndoableDeletion: Identifiable, Sendable {
    public let id = UUID()
    public let label: String
    public let records: [StoredRecord]
    public let date: Date
}

public enum ImportMode: String, Sendable, CaseIterable {
    /// Replace all local data with the backup.
    case replace
    /// Merge: insert new records, newer version wins for existing IDs.
    case merge
}

public struct ImportResult: Sendable {
    public var inserted = 0
    public var updated = 0
    public var skipped = 0
    public var failed = 0
}

/// Central, observable data store of PÓTHOS.
///
/// Holds all entities in memory (personal data volumes are small) and writes
/// changes through to a `PersistenceBackend` (SwiftData in the app). Each
/// entity type lives in its own `EntityCollection` so SwiftUI only re-renders
/// views that read the changed type.
@MainActor
@Observable
public final class PothosStore {
    public let appSettings = EntityCollection<AppSettings>()
    public let profiles = EntityCollection<UserProfile>()
    public let identitySnapshots = EntityCollection<IdentitySnapshot>()
    public let values = EntityCollection<PersonalValue>()
    public let manifestos = EntityCollection<Manifesto>()
    public let lifeAreas = EntityCollection<LifeArea>()
    public let horizons = EntityCollection<Horizon>()
    public let visions = EntityCollection<VisionEntry>()
    public let goals = EntityCollection<Goal>()
    public let milestones = EntityCollection<Milestone>()
    public let actionItems = EntityCollection<ActionItem>()
    public let habits = EntityCollection<Habit>()
    public let habitLogs = EntityCollection<HabitLog>()
    public let pauses = EntityCollection<PausePeriod>()
    public let dailyPlans = EntityCollection<DailyPlan>()
    public let mornings = EntityCollection<MorningCheckIn>()
    public let evenings = EntityCollection<EveningCheckIn>()
    public let traits = EntityCollection<CharacterTrait>()
    public let traitAssessments = EntityCollection<TraitAssessment>()
    public let challenges = EntityCollection<Challenge>()
    public let challengeLogs = EntityCollection<ChallengeLog>()
    public let books = EntityCollection<Book>()
    public let bookNotes = EntityCollection<BookNote>()
    public let readingSessions = EntityCollection<ReadingSession>()
    public let knowledge = EntityCollection<KnowledgeEntry>()
    public let journal = EntityCollection<JournalEntry>()
    public let reviews = EntityCollection<Review>()
    public let decisions = EntityCollection<StrategicDecision>()
    public let achievements = EntityCollection<Achievement>()
    public let competencies = EntityCollection<Competency>()
    public let credentials = EntityCollection<Credential>()
    public let financialGoals = EntityCollection<FinancialGoal>()
    public let financialSnapshots = EntityCollection<FinancialSnapshot>()
    public let workouts = EntityCollection<Workout>()
    public let bodyLogs = EntityCollection<BodyLog>()
    public let programmes = EntityCollection<TransformationProgramme>()
    public let reminders = EntityCollection<Reminder>()

    /// Last persistence error (shown in the UI). nil if everything is saved.
    public private(set) var lastSaveError: String?
    /// Most recent undoable deletion.
    public private(set) var recentDeletion: UndoableDeletion?
    /// Increments on every change (used to refresh widgets / notifications).
    public private(set) var revision = 0
    /// Records that could not be decoded. They stay untouched in the backend
    /// and are included in backups, so no data is ever silently dropped.
    public private(set) var unreadableRecords: [StoredRecord] = []

    @ObservationIgnored public var calendar: Calendar = .current
    @ObservationIgnored public var now: () -> Date = { Date() }
    /// If true, changes are written to the backend on the next main-actor turn.
    @ObservationIgnored public var autoFlush = true
    /// Called after every change batch (app uses it for notifications/widgets).
    @ObservationIgnored public var onChange: (() -> Void)?

    @ObservationIgnored private let backend: PersistenceBackend
    @ObservationIgnored private var registry: [EntityKind: AnyEntityCollection] = [:]
    @ObservationIgnored private var pendingUpserts: [UUID: StoredRecord] = [:]
    @ObservationIgnored private var pendingDeletes: Set<UUID> = []
    @ObservationIgnored private var flushScheduled = false
    @ObservationIgnored private let encoder = PothosCoding.makeEncoder()
    @ObservationIgnored private let decoder = PothosCoding.makeDecoder()

    public init(backend: PersistenceBackend, calendar: Calendar = .current, now: @escaping () -> Date = { Date() }) throws {
        self.backend = backend
        self.calendar = calendar
        self.now = now
        let all: [AnyEntityCollection] = [
            appSettings, profiles, identitySnapshots, values, manifestos, lifeAreas, horizons, visions,
            goals, milestones, actionItems, habits, habitLogs, pauses, dailyPlans, mornings, evenings,
            traits, traitAssessments, challenges, challengeLogs, books, bookNotes, readingSessions,
            knowledge, journal, reviews, decisions, achievements, competencies, credentials,
            financialGoals, financialSnapshots, workouts, bodyLogs, programmes, reminders
        ]
        for c in all { registry[c.entityKind] = c }
        try reload()
    }

    /// All entity kinds have a registered collection (verified by tests).
    public var registeredKinds: Set<EntityKind> { Set(registry.keys) }

    public var today: LocalDay { LocalDay(now(), calendar: calendar) }

    public func collection<T: PothosEntity>(_ type: T.Type) -> EntityCollection<T> {
        guard let c = registry[T.kind] as? EntityCollection<T> else {
            preconditionFailure("No collection registered for \(T.kind)")
        }
        return c
    }

    public func count(of kind: EntityKind) -> Int { registry[kind]?.itemCount ?? 0 }

    // MARK: Loading

    /// (Re)loads everything from the backend, migrating and de-duplicating.
    public func reload() throws {
        let records = try backend.loadAll()
        var byKind: [EntityKind: [StoredRecord]] = [:]
        var unreadable: [StoredRecord] = []
        for record in records {
            guard let kind = EntityKind(rawValue: record.kind) else {
                unreadable.append(record)
                continue
            }
            if record.schemaVersion < PothosSchema.currentVersion {
                if let migrated = try? SchemaMigrator.migrate(record: record) {
                    byKind[kind, default: []].append(migrated)
                    pendingUpserts[migrated.id] = migrated
                } else {
                    unreadable.append(record)
                }
            } else if record.schemaVersion > PothosSchema.currentVersion {
                // Written by a newer app version – keep untouched.
                unreadable.append(record)
            } else {
                byKind[kind, default: []].append(record)
            }
        }
        for (kind, collection) in registry {
            let failed = collection.load(byKind[kind] ?? [], decoder: decoder)
            unreadable.append(contentsOf: failed)
        }
        unreadableRecords = unreadable
        removeDuplicates()
        revision += 1
        if !pendingUpserts.isEmpty || !pendingDeletes.isEmpty { flush() }
    }

    /// Enforces uniqueness rules (one plan/check-in per day, one log per habit
    /// and day, one settings/profile record). Keeps the newest record.
    func removeDuplicates() {
        dedupe(appSettings) { _ in "singleton" }
        dedupe(profiles) { _ in "singleton" }
        dedupe(manifestos) { _ in "singleton" }
        dedupe(dailyPlans) { $0.day.string }
        dedupe(mornings) { $0.day.string }
        dedupe(evenings) { $0.day.string }
        dedupe(habitLogs) { "\($0.habitID.uuidString)|\($0.day.string)" }
        dedupe(traitAssessments) { "\($0.traitID.uuidString)|\($0.day.string)" }
        dedupe(challengeLogs) { "\($0.challengeID.uuidString)|\($0.day.string)" }
        dedupe(reviews) { "\($0.kind.rawValue)|\($0.periodStart.string)" }
    }

    private func dedupe<T: PothosEntity>(_ collection: EntityCollection<T>, key: (T) -> String) {
        var newest: [String: T] = [:]
        var losers: [UUID] = []
        for item in collection.items {
            let k = key(item)
            if let existing = newest[k] {
                let a = collection.updatedAt[existing.id] ?? .distantPast
                let b = collection.updatedAt[item.id] ?? .distantPast
                if b > a {
                    losers.append(existing.id)
                    newest[k] = item
                } else {
                    losers.append(item.id)
                }
            } else {
                newest[k] = item
            }
        }
        for id in losers {
            _ = collection.remove(id)
            pendingDeletes.insert(id)
            pendingUpserts[id] = nil
        }
    }

    // MARK: Saving

    public func save<T: PothosEntity>(_ item: T) {
        let date = now()
        guard collection(T.self).set(item, at: date) else { return }
        enqueueUpsert(item, date: date)
        changed()
    }

    public func save<T: PothosEntity>(_ items: [T]) {
        let date = now()
        var any = false
        for item in items where collection(T.self).set(item, at: date) {
            enqueueUpsert(item, date: date)
            any = true
        }
        if any { changed() }
    }

    private func enqueueUpsert<T: PothosEntity>(_ item: T, date: Date) {
        do {
            let payload = try encoder.encode(item)
            pendingUpserts[item.id] = StoredRecord(id: item.id, kind: T.kind.rawValue,
                                                   schemaVersion: PothosSchema.currentVersion,
                                                   updatedAt: date, payload: payload)
            pendingDeletes.remove(item.id)
        } catch {
            lastSaveError = String(describing: error)
        }
    }

    // MARK: Deleting (undoable)

    /// Deletes the given records (possibly of different kinds) as one undoable step.
    public func deleteRecords(_ refs: [(EntityKind, UUID)], label: String) {
        var removed: [StoredRecord] = []
        for (kind, id) in refs {
            guard let collection = registry[kind] else { continue }
            if let record = try? collection.record(for: id, encoder: encoder) {
                removed.append(record)
            }
            collection.removeItem(id: id)
            pendingUpserts[id] = nil
            pendingDeletes.insert(id)
        }
        guard !removed.isEmpty else { return }
        recentDeletion = UndoableDeletion(label: label, records: removed, date: now())
        changed()
    }

    public func delete<T: PothosEntity>(_ item: T, label: String? = nil) {
        deleteRecords([(T.kind, item.id)], label: label ?? "")
    }

    public func undoLastDeletion() {
        guard let deletion = recentDeletion else { return }
        for record in deletion.records {
            guard let kind = EntityKind(rawValue: record.kind), let collection = registry[kind] else { continue }
            do {
                try collection.insert(record: record, decoder: decoder)
                var restored = record
                restored.updatedAt = now()
                pendingUpserts[record.id] = restored
                pendingDeletes.remove(record.id)
            } catch {
                lastSaveError = String(describing: error)
            }
        }
        recentDeletion = nil
        changed()
    }

    public func clearRecentDeletion() { recentDeletion = nil }

    // MARK: Flushing

    private func changed() {
        revision += 1
        onChange?()
        guard autoFlush, !flushScheduled else { return }
        flushScheduled = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.flushScheduled = false
            self.flush()
        }
    }

    /// Writes all pending changes to the backend. Pending changes are kept on
    /// failure and retried with the next flush.
    public func flush() {
        guard !pendingUpserts.isEmpty || !pendingDeletes.isEmpty else { return }
        let upserts = Array(pendingUpserts.values)
        let deletes = Array(pendingDeletes)
        do {
            try backend.apply(upserts: upserts, deletions: deletes)
            for r in upserts where pendingUpserts[r.id] == r { pendingUpserts[r.id] = nil }
            for id in deletes { pendingDeletes.remove(id) }
            if lastSaveError != nil { lastSaveError = nil }
        } catch {
            lastSaveError = String(describing: error)
        }
    }

    public var hasPendingChanges: Bool { !pendingUpserts.isEmpty || !pendingDeletes.isEmpty }

    // MARK: Bulk operations (backup / restore)

    /// All records including unreadable ones – the basis for full backups.
    public func allRecords() throws -> [StoredRecord] {
        var result: [StoredRecord] = []
        for kind in EntityKind.allCases {
            if let c = registry[kind] { result.append(contentsOf: try c.encodedRecords(encoder: encoder)) }
        }
        result.append(contentsOf: unreadableRecords)
        return result
    }

    /// Replaces or merges data with imported records.
    @discardableResult
    public func importRecords(_ records: [StoredRecord], mode: ImportMode) throws -> ImportResult {
        flush()
        var result = ImportResult()
        switch mode {
        case .replace:
            try backend.replaceAll(with: records)
            pendingUpserts = [:]
            pendingDeletes = []
            try reload()
            result.inserted = records.count - unreadableRecords.count
            result.failed = unreadableRecords.count
        case .merge:
            var upserts: [StoredRecord] = []
            for record in records {
                guard let kind = EntityKind(rawValue: record.kind), let collection = registry[kind] else {
                    result.failed += 1
                    continue
                }
                let existing = try collection.record(for: record.id, encoder: encoder)
                if let existing {
                    if record.updatedAt > existing.updatedAt {
                        do {
                            try collection.insert(record: record, decoder: decoder)
                            upserts.append(record)
                            result.updated += 1
                        } catch { result.failed += 1 }
                    } else {
                        result.skipped += 1
                    }
                } else {
                    do {
                        try collection.insert(record: record, decoder: decoder)
                        upserts.append(record)
                        result.inserted += 1
                    } catch { result.failed += 1 }
                }
            }
            try backend.apply(upserts: upserts, deletions: [])
            removeDuplicates()
            flush()
        }
        recentDeletion = nil
        revision += 1
        onChange?()
        return result
    }

    /// Deletes all data (controlled full deletion, section 27).
    public func deleteAllData() throws {
        try backend.replaceAll(with: [])
        pendingUpserts = [:]
        pendingDeletes = []
        for c in registry.values { c.removeAllItems() }
        unreadableRecords = []
        recentDeletion = nil
        revision += 1
        onChange?()
    }

    /// Removes records by ID regardless of kind (used for sample data removal).
    public func deleteRecords(ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        for collection in registry.values {
            for id in collection.ids() where ids.contains(id) {
                collection.removeItem(id: id)
                pendingUpserts[id] = nil
                pendingDeletes.insert(id)
            }
        }
        changed()
    }
}
