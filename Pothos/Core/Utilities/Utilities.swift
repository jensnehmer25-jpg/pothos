import SwiftUI
import UIKit
import PothosKit

/// UIKit share sheet for generated files (backups, CSV, PDF, Markdown).
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    var onComplete: ((Bool) -> Void)? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        vc.completionWithItemsHandler = { _, completed, _, _ in onComplete?(completed) }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// A file ready to be shared.
struct ShareFile: Identifiable {
    let id = UUID()
    let url: URL
}

enum TempFiles {
    /// Writes text or data into a temporary file with the given name.
    static func write(_ data: Data, name: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }

    static func write(_ text: String, name: String) throws -> URL {
        try write(Data(text.utf8), name: name)
    }

    static func cleanUp() {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
    }
}

enum Formatters {
    static func date(_ day: LocalDay, style: DateFormatter.Style = .medium) -> String {
        let f = DateFormatter()
        f.dateStyle = style
        f.timeStyle = .none
        return f.string(from: day.noon())
    }

    static func weekdayDate(_ day: LocalDay) -> String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return f.string(from: day.noon())
    }

    static func monthYear(_ day: LocalDay) -> String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMMyyyy")
        return f.string(from: day.noon())
    }

    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    static func dateTime(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    static func relative(_ day: LocalDay, today: LocalDay) -> String {
        let d = today.days(until: day)
        switch d {
        case 0: return String(localized: "Heute")
        case 1: return String(localized: "Morgen")
        case -1: return String(localized: "Gestern")
        case 2...13: return String(localized: "in \(d) Tagen")
        case (-13)...(-2): return String(localized: "vor \(-d) Tagen")
        default: return date(day)
        }
    }

    static func minutes(_ m: Int) -> String {
        if m < 60 { return "\(m) Min." }
        let h = m / 60
        let r = m % 60
        return r == 0 ? "\(h) Std." : "\(h) Std. \(r) Min."
    }
}

extension Optional where Wrapped == String {
    var orEmpty: String { self ?? "" }
}

/// Convenience to build pick items from store collections.
@MainActor
enum Picks {
    static func goals(_ store: PothosStore, excluding: Set<UUID> = []) -> [PickItem] {
        store.goals.items.filter { !excluding.contains($0.id) && $0.status != .discarded }
            .sorted { $0.sortIndex < $1.sortIndex }
            .map { PickItem(id: $0.id, title: $0.title, subtitle: $0.status.label) }
    }

    static func habits(_ store: PothosStore) -> [PickItem] {
        store.activeHabits.map { PickItem(id: $0.id, title: $0.name, subtitle: $0.targetSummary) }
    }

    static func books(_ store: PothosStore) -> [PickItem] {
        store.books.items.sorted { $0.title < $1.title }.map { PickItem(id: $0.id, title: $0.title, subtitle: $0.author) }
    }

    static func traits(_ store: PothosStore) -> [PickItem] {
        store.traits.items.filter(\.isActive).sorted { $0.sortIndex < $1.sortIndex }.map { PickItem(id: $0.id, title: $0.name, subtitle: $0.pillar.label) }
    }

    static func areas(_ store: PothosStore) -> [PickItem] {
        store.activeLifeAreas.map { PickItem(id: $0.id, title: $0.name) }
    }

    static func horizons(_ store: PothosStore) -> [PickItem] {
        store.activeHorizons.map { PickItem(id: $0.id, title: $0.name) }
    }

    static func knowledge(_ store: PothosStore, excluding: UUID? = nil) -> [PickItem] {
        store.knowledge.items.filter { $0.id != excluding }.sorted { $0.createdAt > $1.createdAt }
            .map { PickItem(id: $0.id, title: $0.title.isBlank ? String($0.body.prefix(40)) : $0.title, subtitle: $0.kind.label) }
    }

    static func competencies(_ store: PothosStore) -> [PickItem] {
        store.competencies.items.sorted { $0.sortIndex < $1.sortIndex }.map { PickItem(id: $0.id, title: $0.name, subtitle: $0.category) }
    }
}
