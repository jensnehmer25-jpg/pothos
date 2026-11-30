import Foundation
import UIKit
import PothosKit

/// Stores images (book covers, journal photos) as files in the media folder.
enum MediaStore {
    static func url(for name: String) -> URL { AppPaths.media.appendingPathComponent(name) }

    /// Saves an image as JPEG (max. 1600 px) and returns the file name.
    static func saveImage(_ data: Data, prefix: String) throws -> String {
        try AppPaths.prepare()
        let name = "\(prefix)-\(UUID().uuidString).jpg"
        let output: Data
        if let image = UIImage(data: data), let jpeg = downscaled(image, maxSide: 1600).jpegData(compressionQuality: 0.82) {
            output = jpeg
        } else {
            output = data
        }
        try output.write(to: url(for: name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return name
    }

    static func image(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        return UIImage(contentsOfFile: url(for: name).path)
    }

    static func delete(_ name: String?) {
        guard let name, !name.isEmpty else { return }
        try? FileManager.default.removeItem(at: url(for: name))
    }

    /// All media files (for full backups).
    static func allFiles() -> [String: Data] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: AppPaths.media.path) else { return [:] }
        var result: [String: Data] = [:]
        for name in names where !name.hasPrefix(".") {
            if let data = try? Data(contentsOf: url(for: name)) { result[name] = data }
        }
        return result
    }

    static func restore(_ files: [String: Data]) {
        try? AppPaths.prepare()
        for (name, data) in files {
            try? data.write(to: url(for: name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    static func deleteAll() {
        try? FileManager.default.removeItem(at: AppPaths.media)
        try? AppPaths.prepare()
    }

    private static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let size = image.size
        let scale = min(1, maxSide / max(size.width, size.height))
        guard scale < 1 else { return image }
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: target).image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
    }
}

/// Full JSON backups, automatic local backups and restore (see BACKUP.md).
@MainActor
enum BackupService {
    static var appVersion: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }

    /// Creates a backup file in the temporary folder for sharing.
    static func makeShareableBackup(store: PothosStore, includeMedia: Bool = true) throws -> URL {
        store.flush()
        let data = try BackupCodec.makeBackup(records: try store.allRecords(), media: includeMedia ? MediaStore.allFiles() : [:], appVersion: appVersion)
        let url = try TempFiles.write(data, name: BackupCodec.suggestedFileName())
        store.updateSettings { $0.lastBackupAt = Date() }
        return url
    }

    /// Writes a local backup into Application Support/Pothos/Backups and
    /// keeps the newest `keep` files. Used daily and before destructive imports.
    @discardableResult
    static func writeLocalBackup(store: PothosStore, reason: String = "auto", keep: Int = 10) throws -> URL {
        store.flush()
        try AppPaths.prepare()
        let data = try BackupCodec.makeBackup(records: try store.allRecords(), media: MediaStore.allFiles(), appVersion: appVersion)
        let name = BackupCodec.suggestedFileName().replacingOccurrences(of: ".json", with: "-\(reason).json")
        let url = AppPaths.autoBackups.appendingPathComponent(name)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        prune(keep: keep)
        return url
    }

    static func autoBackupIfNeeded(store: PothosStore) {
        let s = store.settings
        guard s.autoBackupEnabled, !store.profiles.items.isEmpty else { return }
        if let last = s.lastAutoBackupAt, Date().timeIntervalSince(last) < 20 * 3600 { return }
        do {
            try writeLocalBackup(store: store, reason: "auto", keep: 10)
            store.updateSettings { $0.lastAutoBackupAt = Date() }
        } catch {
            // A failed automatic backup must never block the app.
        }
    }

    static func localBackups() -> [URL] {
        let fm = FileManager.default
        let urls = (try? fm.contentsOfDirectory(at: AppPaths.autoBackups, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        return urls.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    private static func prune(keep: Int) {
        for url in localBackups().dropFirst(keep) { try? FileManager.default.removeItem(at: url) }
    }

    struct Inspection {
        let envelope: BackupEnvelope
        let report: BackupValidationReport
    }

    static func inspect(url: URL) throws -> Inspection {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        let envelope = try BackupCodec.read(data)
        return Inspection(envelope: envelope, report: BackupCodec.validate(envelope))
    }

    /// Restores an inspected backup. A safety backup of the current data is
    /// always written first.
    static func restore(_ inspection: Inspection, mode: ImportMode, store: PothosStore) throws -> ImportResult {
        try writeLocalBackup(store: store, reason: "before-import", keep: 12)
        let result = try store.importRecords(inspection.report.validRecords, mode: mode)
        MediaStore.restore(BackupCodec.media(of: inspection.envelope))
        return result
    }
}
