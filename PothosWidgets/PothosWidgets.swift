import WidgetKit
import SwiftUI
import PothosKit

// Optional WidgetKit extension (Phase 4). Built only via `project.widgets.yml`
// because it needs an App Group shared with the app (see CAPABILITIES.md).
// The app publishes a privacy-reduced `WidgetSnapshot` into the App Group.

struct PothosEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let isPlaceholder: Bool
}

struct PothosProvider: TimelineProvider {
    private var appGroupID: String {
        let bundle = Bundle.main.bundleIdentifier ?? "de.example.pothos.widgets"
        let base = bundle.hasSuffix(".widgets") ? String(bundle.dropLast(".widgets".count)) : bundle
        return "group." + base
    }

    private func load() -> WidgetSnapshot? {
        guard let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent(WidgetSnapshot.fileName),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? PothosCoding.makeDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func placeholder(in context: Context) -> PothosEntry {
        PothosEntry(date: Date(), snapshot: .placeholder, isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (PothosEntry) -> Void) {
        completion(PothosEntry(date: Date(), snapshot: load() ?? .placeholder, isPlaceholder: load() == nil))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PothosEntry>) -> Void) {
        let snapshot = load()
        let entry = PothosEntry(date: Date(), snapshot: snapshot ?? .placeholder, isPlaceholder: snapshot == nil)
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

private let gold = Color(red: 0.72, green: 0.61, blue: 0.38)
private let ink = Color(red: 0.93, green: 0.91, blue: 0.87)
private let muted = Color(red: 0.66, green: 0.66, blue: 0.66)

struct PothosWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PothosEntry

    var body: some View {
        let s = entry.snapshot
        let isToday = s.day == LocalDay.today()
        switch family {
        case .accessoryCircular:
            Gauge(value: Double(s.habitsDone), in: 0...Double(max(1, s.habitsTotal))) {
                Text("Π")
            } currentValueLabel: {
                Text("\(s.habitsDone)")
            }
            .gaugeStyle(.accessoryCircularCapacity)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("PÓTHOS").font(.caption2.weight(.semibold))
                Text(isToday && !s.mission.isEmpty ? s.mission : "Tagesmission festlegen").font(.caption).lineLimit(2)
                Text("Gewohnheiten \(s.habitsDone)/\(s.habitsTotal)").font(.caption2)
            }
        case .systemSmall:
            VStack(alignment: .leading, spacing: 8) {
                Text("TAGESMISSION").font(.system(size: 9, weight: .semibold)).tracking(1).foregroundStyle(gold)
                Text(isToday && !s.mission.isEmpty ? s.mission : "Welche Handlung bringt dich heute deinem zukünftigen Ich näher?")
                    .font(.system(.footnote, design: .serif)).foregroundStyle(ink).lineLimit(4)
                Spacer(minLength: 0)
                ProgressView(value: Double(s.habitsDone), total: Double(max(1, s.habitsTotal))).tint(gold)
                Text("\(s.habitsDone)/\(s.habitsTotal) Gewohnheiten").font(.caption2).foregroundStyle(muted)
            }
        case .systemMedium:
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("PRIORITÄTEN").font(.system(size: 9, weight: .semibold)).tracking(1).foregroundStyle(gold)
                    if !isToday || s.priorities.isEmpty {
                        Text("Noch keine Prioritäten für heute.").font(.caption).foregroundStyle(muted)
                    }
                    ForEach(Array((isToday ? s.priorities : []).prefix(3).enumerated()), id: \.offset) { _, p in
                        Label(p.text, systemImage: p.isDone ? "checkmark.circle.fill" : "circle")
                            .font(.caption).foregroundStyle(p.isDone ? muted : ink).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("HEUTE").font(.system(size: 9, weight: .semibold)).tracking(1).foregroundStyle(gold)
                    Text("\(s.habitsDone)/\(s.habitsTotal)").font(.system(.title2, design: .serif)).foregroundStyle(ink)
                    if let book = s.bookTitle {
                        Text(book).font(.caption2).foregroundStyle(muted).lineLimit(2)
                        ProgressView(value: s.bookProgress ?? 0).tint(gold)
                    }
                }
                .frame(width: 100)
            }
        default:
            VStack(alignment: .leading, spacing: 10) {
                Text("PÓTHOS").font(.system(.caption, design: .serif).weight(.semibold)).tracking(4).foregroundStyle(gold)
                Text(isToday && !s.mission.isEmpty ? s.mission : "Tagesmission festlegen").font(.system(.headline, design: .serif)).foregroundStyle(ink).lineLimit(3)
                Divider().overlay(gold.opacity(0.5))
                ForEach(Array((isToday ? s.priorities : []).prefix(3).enumerated()), id: \.offset) { _, p in
                    Label(p.text, systemImage: p.isDone ? "checkmark.circle.fill" : "circle").font(.subheadline).foregroundStyle(ink).lineLimit(1)
                }
                HStack {
                    Text("Gewohnheiten").font(.caption).foregroundStyle(muted)
                    Spacer()
                    Text("\(s.habitsDone)/\(s.habitsTotal)").font(.caption.monospacedDigit()).foregroundStyle(ink)
                }
                if let book = s.bookTitle {
                    HStack { Text(book).font(.caption).foregroundStyle(muted).lineLimit(1); Spacer(); Text("\(Int(((s.bookProgress ?? 0) * 100).rounded())) %").font(.caption).foregroundStyle(ink) }
                }
                if let goal = s.focusGoal {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Fokusziel: \(goal)").font(.caption).foregroundStyle(ink).lineLimit(1)
                        ProgressView(value: s.focusGoalProgress ?? 0).tint(gold)
                    }
                }
                if let m = s.nextMilestone {
                    Text("Meilenstein: \(m)\(s.nextMilestoneDay.map { " · \($0.string)" } ?? "")").font(.caption2).foregroundStyle(muted).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

struct PothosTodayWidget: Widget {
    let kind = "PothosToday"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PothosProvider()) { entry in
            PothosWidgetView(entry: entry)
                .containerBackground(for: .widget) { Color(red: 0.063, green: 0.063, blue: 0.063) }
        }
        .configurationDisplayName("PÓTHOS – Heute")
        .description("Tagesmission, Prioritäten, Gewohnheiten und Lesefortschritt.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular])
    }
}

@main
struct PothosWidgetBundle: WidgetBundle {
    var body: some Widget {
        PothosTodayWidget()
    }
}
