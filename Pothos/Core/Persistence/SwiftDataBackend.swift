import Foundation
import SwiftData
import PothosKit

// MARK: - Versioned SwiftData schema

/// SwiftData stores PÓTHOS entities as versioned JSON documents in a single
/// model. The SwiftData schema therefore stays stable while the domain model
/// evolves through tested JSON migrations (`SchemaMigrator` in PothosKit).
/// See ARCHITECTURE.md, ADR-002.
enum PothosSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [RecordEntity.self] }

    @Model
    final class RecordEntity {
        @Attribute(.unique) var id: UUID
        var kind: String
        var schemaVersion: Int
        var updatedAt: Date
        var payload: Data

        init(id: UUID, kind: String, schemaVersion: Int, updatedAt: Date, payload: Data) {
            self.id = id
            self.kind = kind
            self.schemaVersion = schemaVersion
            self.updatedAt = updatedAt
            self.payload = payload
        }
    }
}

typealias RecordEntity = PothosSchemaV1.RecordEntity

enum PothosMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [PothosSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

// MARK: - File locations

enum AppPaths {
    static var root: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Pothos", isDirectory: true)
    }
    static var store: URL { root.appendingPathComponent("Pothos.store") }
    static var media: URL { root.appendingPathComponent("Media", isDirectory: true) }
    static var autoBackups: URL { root.appendingPathComponent("Backups", isDirectory: true) }

    /// Creates the folders with iOS data protection. Class "until first user
    /// authentication" keeps background tasks (notifications, widgets) working.
    static func prepare() throws {
        let fm = FileManager.default
        for dir in [root, media, autoBackups] {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true,
                                   attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        }
    }
}

// MARK: - Backend

/// `PersistenceBackend` implementation on top of SwiftData.
/// Used exclusively from the main actor (through `PothosStore`).
final class SwiftDataBackend: PersistenceBackend {
    let container: ModelContainer
    private let context: ModelContext
    private var index: [UUID: RecordEntity] = [:]

    init(container: ModelContainer) {
        self.container = container
        self.context = ModelContext(container)
        self.context.autosaveEnabled = false
    }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: PothosSchemaV1.self)
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration("PothosTest", schema: schema, isStoredInMemoryOnly: true, allowsSave: true, cloudKitDatabase: .none)
        } else {
            try AppPaths.prepare()
            configuration = ModelConfiguration("Pothos", schema: schema, url: AppPaths.store, allowsSave: true, cloudKitDatabase: .none)
        }
        return try ModelContainer(for: schema, migrationPlan: PothosMigrationPlan.self, configurations: [configuration])
    }

    func loadAll() throws -> [StoredRecord] {
        let entities = try context.fetch(FetchDescriptor<RecordEntity>())
        index = [:]
        for e in entities { index[e.id] = e }
        return entities.map { StoredRecord(id: $0.id, kind: $0.kind, schemaVersion: $0.schemaVersion, updatedAt: $0.updatedAt, payload: $0.payload) }
    }

    func apply(upserts: [StoredRecord], deletions: [UUID]) throws {
        if index.isEmpty { _ = try loadAll() }
        for r in upserts {
            if let existing = index[r.id] {
                existing.kind = r.kind
                existing.schemaVersion = r.schemaVersion
                existing.updatedAt = r.updatedAt
                existing.payload = r.payload
            } else {
                let entity = RecordEntity(id: r.id, kind: r.kind, schemaVersion: r.schemaVersion, updatedAt: r.updatedAt, payload: r.payload)
                context.insert(entity)
                index[r.id] = entity
            }
        }
        for id in deletions {
            if let existing = index[id] {
                context.delete(existing)
                index[id] = nil
            }
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            _ = try? loadAll()
            throw error
        }
    }

    func replaceAll(with records: [StoredRecord]) throws {
        _ = try loadAll()
        for entity in index.values { context.delete(entity) }
        index = [:]
        try context.save()
        for r in records {
            let entity = RecordEntity(id: r.id, kind: r.kind, schemaVersion: r.schemaVersion, updatedAt: r.updatedAt, payload: r.payload)
            context.insert(entity)
            index[r.id] = entity
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            _ = try? loadAll()
            throw error
        }
    }
}
