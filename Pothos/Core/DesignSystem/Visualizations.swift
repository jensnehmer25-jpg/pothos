import SwiftUI
import PothosKit

// MARK: - Radar chart

struct RadarSeries: Identifiable {
    let id: String
    let label: String
    /// Values 0…max, one per axis (nil = no data → drawn at 0 and marked).
    let values: [Double?]
    let color: Color
    var dashed = false
}

/// Native radar chart drawn with `Canvas` (Swift Charts has no radar type).
struct RadarChart: View {
    let axes: [String]
    let series: [RadarSeries]
    var maxValue: Double = 10

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let size = min(geo.size.width, geo.size.height)
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                let radius = max(40, size / 2 - 60)
                ZStack {
                    Canvas { ctx, _ in
                        guard axes.count >= 3 else { return }
                        // Grid
                        for ring in 1...5 {
                            let r = radius * CGFloat(ring) / 5
                            ctx.stroke(polygon(center: center, radius: r, count: axes.count), with: .color(Theme.border), lineWidth: 0.6)
                        }
                        for i in 0..<axes.count {
                            var p = Path()
                            p.move(to: center)
                            p.addLine(to: point(center: center, radius: radius, index: i, count: axes.count))
                            ctx.stroke(p, with: .color(Theme.border), lineWidth: 0.6)
                        }
                        // Series
                        for s in series {
                            var path = Path()
                            for (i, v) in s.values.enumerated() {
                                let r = radius * CGFloat(max(0, min(maxValue, v ?? 0)) / maxValue)
                                let pt = point(center: center, radius: r, index: i, count: axes.count)
                                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                            }
                            path.closeSubpath()
                            ctx.fill(path, with: .color(s.color.opacity(s.dashed ? 0.04 : 0.18)))
                            ctx.stroke(path, with: .color(s.color), style: StrokeStyle(lineWidth: 1.6, dash: s.dashed ? [4, 3] : []))
                        }
                    }
                    ForEach(Array(axes.enumerated()), id: \.offset) { i, name in
                        let pt = point(center: center, radius: radius + 26, index: i, count: axes.count)
                        Text(name)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)
                            .frame(width: 64)
                            .position(pt)
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            HStack(spacing: 14) {
                ForEach(series) { s in
                    HStack(spacing: 4) {
                        Circle().fill(s.color).frame(width: 8, height: 8)
                        Text(s.label).font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(accessibilitySummary))
    }

    private var accessibilitySummary: String {
        series.map { s in
            s.label + ": " + zip(axes, s.values).map { "\($0) \($1.map { NumberText.format($0, maxFraction: 1) } ?? "–")" }.joined(separator: ", ")
        }.joined(separator: ". ")
    }

    private func point(center: CGPoint, radius: CGFloat, index: Int, count: Int) -> CGPoint {
        let angle = (Double(index) / Double(count)) * 2 * Double.pi - Double.pi / 2
        return CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
    }

    private func polygon(center: CGPoint, radius: CGFloat, count: Int) -> Path {
        var p = Path()
        for i in 0..<count {
            let pt = point(center: center, radius: radius, index: i, count: count)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Calendar heatmap

/// GitHub-style heatmap: columns = weeks, rows = weekdays (Monday first).
struct HeatmapGrid: View {
    let range: DayRange
    /// 0…1 intensity, nil = not due / neutral.
    let values: [LocalDay: Double]
    var neutral: Set<LocalDay> = []
    var tint: Color = Theme.accent
    var cell: CGFloat = 12

    var body: some View {
        let weeks = range.weeks()
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 3) {
                    ForEach(Array(weeks.enumerated()), id: \.offset) { idx, week in
                        VStack(spacing: 3) {
                            ForEach(1...7, id: \.self) { weekday in
                                let day = week.start.startOfWeek().adding(days: weekday - 1)
                                RoundedRectangle(cornerRadius: 2.5)
                                    .fill(color(for: day))
                                    .frame(width: cell, height: cell)
                                    .opacity(range.contains(day) ? 1 : 0)
                            }
                        }
                        .id(idx)
                    }
                }
                .padding(.vertical, 2)
            }
            .onAppear { proxy.scrollTo(weeks.count - 1, anchor: .trailing) }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Kalender-Heatmap"))
        .accessibilityValue(Text("\(values.values.filter { $0 >= 1 }.count) erfüllte Tage"))
    }

    private func color(for day: LocalDay) -> Color {
        if neutral.contains(day) { return Theme.border.opacity(0.35) }
        guard let v = values[day] else { return Theme.border.opacity(0.25) }
        if v <= 0 { return Theme.caution.opacity(0.25) }
        return tint.opacity(0.25 + 0.75 * min(1, v))
    }
}

// MARK: - Gantt

struct GanttItem: Identifiable {
    let id: UUID
    let title: String
    let start: LocalDay
    let end: LocalDay
    let progress: Double
    let color: Color
    let depth: Int
    var milestones: [LocalDay] = []
}

/// Horizontal timeline of goals with milestones.
struct GanttChart: View {
    let items: [GanttItem]
    let today: LocalDay
    var dayWidth: CGFloat = 3
    var rowHeight: CGFloat = 34

    var body: some View {
        let start = (items.map(\.start).min() ?? today).startOfMonth
        let end = max(items.map(\.end).max() ?? today, today).endOfMonth
        let months = DayRange(start: start, end: end).months()
        let totalWidth = CGFloat(start.days(until: end) + 1) * dayWidth
        ScrollView(.horizontal, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(months, id: \.start) { m in
                        Text(monthLabel(m.start))
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: CGFloat(m.count) * dayWidth, alignment: .leading)
                            .padding(.bottom, 4)
                            .overlay(alignment: .leading) { Rectangle().fill(Theme.border).frame(width: 0.5) }
                    }
                }
                ZStack(alignment: .topLeading) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                        let x = CGFloat(start.days(until: item.start)) * dayWidth
                        let w = max(dayWidth * 2, CGFloat(item.start.days(until: item.end) + 1) * dayWidth)
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 5).fill(item.color.opacity(0.22))
                            RoundedRectangle(cornerRadius: 5).fill(item.color.opacity(0.75)).frame(width: w * max(0, min(1, item.progress)))
                            Text(item.title)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                                .padding(.horizontal, 6)
                                .fixedSize()
                        }
                        .frame(width: w, height: rowHeight - 10)
                        .offset(x: x, y: CGFloat(idx) * rowHeight + 5)
                        ForEach(item.milestones, id: \.self) { m in
                            Image(systemName: "diamond.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(Theme.accent)
                                .offset(x: CGFloat(start.days(until: m)) * dayWidth - 4, y: CGFloat(idx) * rowHeight + 1)
                        }
                    }
                    Rectangle()
                        .fill(Theme.caution)
                        .frame(width: 1.5, height: CGFloat(max(1, items.count)) * rowHeight)
                        .offset(x: CGFloat(start.days(until: today)) * dayWidth)
                }
                .frame(width: totalWidth, height: CGFloat(max(1, items.count)) * rowHeight, alignment: .topLeading)
            }
            .padding(.vertical, 6)
        }
    }

    private func monthLabel(_ day: LocalDay) -> String {
        let f = DateFormatter()
        f.dateFormat = day.month == 1 ? "MMM yy" : "MMM"
        return f.string(from: day.noon())
    }
}
