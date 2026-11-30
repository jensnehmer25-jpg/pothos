import Foundation

/// Storage engine for `StoredRecord` documents. The iOS app uses a SwiftData
/// implementation; tests and the fallback mode use the backends below.
public protocol PersistenceBackend: AnyObject {
    func loadAll() throws -> [StoredRecord]
    /// Atomically applies upserts and deletions.
    func apply(upserts: [StoredRecord], deletions: [UUID]) throws
    /// Replaces the complete content (used for backup restore).
    func replaceAll(with records: [StoredRecord]) throws
}

public final class InMemoryBackend: PersistenceBackend {
    public private(set) var records: [UUID: StoredRecord] = [:]
    public private(set) var applyCount = 0
    public var failNextApply = false

    public init(records: [StoredRecord] = []) {
        for r in records { self.records[r.id] = r }
    }

    public func loadAll() throws -> [StoredRecord] { Array(records.values) }

    public func apply(upserts: [StoredRecord], deletions: [UUID]) throws {
        if failNextApply {
            failNextApply = false
            throw CocoaError(.fileWriteUnknown)
        }
        applyCount += 1
        for r in upserts { records[r.id] = r }
        for id in deletions { records[id] = nil }
    }

    public func replaceAll(with records: [StoredRecord]) throws {
        self.records = [:]
        for r in records { self.records[r.id] = r }
    }
}

/// Stores all records in a single JSON file with atomic writes.
/// Used by tests (to simulate an app restart) and as a fallback store.
public final class JSONFileBackend: PersistenceBackend {
    private struct FileRecord: Codable {
        var id: UUID
        var kind: String
        var schemaVersion: Int
        var updatedAt: Date
        var payload: JSONValue
    }

    public let url: URL
    private var cache: [UUID: StoredRecord]?

    public init(url: URL) {
        self.url = url
    }

    public func loadAll() throws -> [StoredRecord] {
        if let cache { return Array(cache.values) }
        guard FileManager.default.fileExists(atPath: url.path) else {
            cache = [:]
            return []
        }
        let data = try Data(contentsOf: url)
        let decoder = PothosCoding.makeDecoder()
        let encoder = PothosCoding.makeEncoder()
        let file = try decoder.decode([FileRecord].self, from: data)
        var map: [UUID: StoredRecord] = [:]
        for f in file {
            map[f.id] = StoredRecord(id: f.id, kind: f.kind, schemaVersion: f.schemaVersion,
                                     updatedAt: f.updatedAt, payload: try encoder.encode(f.payload))
        }
        cache = map
        return Array(map.values)
    }

    public func apply(upserts: [StoredRecord], deletions: [UUID]) throws {
        var map = try currentMap()
        for r in upserts { map[r.id] = r }
        for id in deletions { map[id] = nil }
        try write(map)
    }

    public func replaceAll(with records: [StoredRecord]) throws {
        var map: [UUID: StoredRecord] = [:]
        for r in records { map[r.id] = r }
        try write(map)
    }

    private func currentMap() throws -> [UUID: StoredRecord] {
        if let cache { return cache }
        _ = try loadAll()
        return cache ?? [:]
    }

    private func write(_ map: [UUID: StoredRecord]) throws {
        let decoder = PothosCoding.makeDecoder()
        let file = try map.values.sorted { $0.id.uuidString < $1.id.uuidString }.map {
            FileRecord(id: $0.id, kind: $0.kind, schemaVersion: $0.schemaVersion,
                       updatedAt: $0.updatedAt, payload: try decoder.decode(JSONValue.self, from: $0.payload))
        }
        let data = try PothosCoding.makeEncoder().encode(file)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
        cache = map
    }
}
