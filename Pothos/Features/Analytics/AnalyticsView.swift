import SwiftUI
import Charts
import PothosKit

struct AnalyticsView: View {
    @Environment(PothosStore.self) private var store
    @State private var range: AnalyticsRange = .last30
    @State private var customStart = LocalDay.today().adding(days: -60)
    @State private var customEnd = LocalDay.today()
    @State private var useCustom = false

    var body: some View {
        let today = store.today
        let selected: AnalyticsRange = useCustom ? .custom(customStart, customEnd) : range
        let r = selected.range(today: today, earliest: AnalyticsEngine.earliestDay(store), firstWeekday: store.settings.firstWeekday)
        let settings = store.settings
        List {
            Section {
                Picker("Zeitraum", selection: $range) {
                    ForEach(AnalyticsRange.presets) { Text($0.label).tag($0) }
                }
                .disabled(useCustom)
                Toggle("Benutzerdefinierter Zeitraum", isOn: $useCustom)
                if useCustom {
                    DayField(title: String(localized: "Von"), day: $customStart)
                    DayField(title: String(localized: "Bis"), day: $customEnd)
                }
            } footer: {
                Text("\(Formatters.date(r.start)) – \(Formatters.date(r.end)). Es werden ausschließlich fällige Aktivitäten berücksichtigt; fehlende Daten gelten nicht als Misserfolg. Kausale Zusammenhänge werden nicht behauptet.")
            }
            if settings.activityIndexEnabled {
                Section {
                    ScoreCard(score: AnalyticsEngine.activityIndex(store: store, range: r), tint: Theme.accent)
                } header: {
                    Text("PÓTHOS Activity Index")
                }
            }
            Section("Säulen-Scores") {
                ForEach(Pillar.allCases) { p in
                    ScoreCard(score: AnalyticsEngine.pillarScore(p, store: store, range: r), tint: p.color)
                }
            }
            ChartSection(title: String(localized: "Gewohnheiten – Erfüllungsquote (%)"), points: AnalyticsEngine.habitRateSeries(store, range: r), color: Pillar.aurelius.color, bar: true, maxY: 100)
            ChartSection(title: String(localized: "Energielevel"), points: AnalyticsEngine.energySeries(store, range: r), color: Theme.accent, bar: false, maxY: 10)
            ChartSection(title: String(localized: "Subjektive Disziplin & Selbstbeherrschung"), points: AnalyticsEngine.ratingSeries(store, range: r, dimensions: [.discipline, .selfControl, .focus]), color: Pillar.machiavelli.color, bar: false, maxY: 10)
            ChartSection(title: String(localized: "Lesezeit (Minuten)"), points: AnalyticsEngine.readingMinutesSeries(store, range: r), color: Pillar.aristotle.color, bar: true)
            ChartSection(title: String(localized: "Deep Work (Minuten)"), points: AnalyticsEngine.deepWorkSeries(store, range: r), color: Pillar.aurelius.color, bar: true)
            ChartSection(title: String(localized: "Trainings"), points: AnalyticsEngine.workoutSeries(store, range: r), color: Pillar.aurelius.color, bar: true)
            ChartSection(title: String(localized: "Dokumentierte Erkenntnisse"), points: AnalyticsEngine.knowledgeSeries(store, range: r), color: Pillar.aristotle.color, bar: true)
            ChartSection(title: String(localized: "Erreichte Meilensteine"), points: AnalyticsEngine.milestoneSeries(store, range: r), color: Pillar.alexander.color, bar: true)
            ChartSection(title: String(localized: "Regelmäßigkeit der Reflexion (Check-ins)"), points: AnalyticsEngine.reflectionSeries(store, range: r), color: Theme.accent, bar: true)
            Section("Charakterentwicklung (Selbsteinschätzung)") {
                NavigationLink("Radar-Diagramm öffnen") { CharacterView() }
            }
            DistributionSection(title: String(localized: "Fortschritt aktiver Ziele (%)"), items: AnalyticsEngine.goalProgressSeries(store))
            DistributionSection(title: String(localized: "Aktivitäten nach Lebensbereich"), items: AnalyticsEngine.distributionByArea(store, range: r))
            DistributionSection(title: String(localized: "Aktivitäten nach Säule"), items: AnalyticsEngine.distributionByPillar(store, range: r))
        }
        .pothosBackground()
        .navigationTitle("Analytik")
    }
}

/// Transparent score: value, components, numerators, weights and period.
struct ScoreCard: View {
    let score: CompositeScore
    let tint: Color
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(score.title).font(.subheadline.weight(.medium))
                Spacer()
                Text(score.value.map { "\(Int($0.rounded()))" } ?? "–")
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(tint)
            }
            ProgressBar(value: (score.value ?? 0) / 100, tint: tint)
            DisclosureGroup("Berechnung", isExpanded: $expanded) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(score.explanation).font(.caption).foregroundStyle(Theme.textSecondary)
                    ForEach(score.components) { c in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(c.label).font(.caption.weight(.medium))
                                Spacer()
                                Text(c.value.map { NumberText.percent($0) } ?? "keine Daten").font(.caption.monospacedDigit())
                            }
                            Text("\(NumberText.format(c.numerator, maxFraction: 2)) / \(NumberText.format(c.denominator, maxFraction: 2)) · Gewicht \(NumberText.format(c.weight))")
                                .font(.caption2).foregroundStyle(Theme.textSecondary)
                            Text(c.explanation).font(.caption2).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
            }
            .font(.caption)
        }
        .padding(.vertical, 4)
    }
}

struct ChartSection: View {
    let title: String
    let points: [ChartPoint]
    let color: Color
    var bar: Bool = true
    var maxY: Double? = nil

    var body: some View {
        if points.contains(where: { $0.value > 0 }) {
            Section(title) {
                Chart(points) { p in
                    if bar {
                        BarMark(x: .value("Zeitraum", p.day.noon()), y: .value("Wert", p.value))
                            .foregroundStyle(by: .value("Reihe", p.series))
                    } else {
                        LineMark(x: .value("Zeitraum", p.day.noon()), y: .value("Wert", p.value))
                            .foregroundStyle(by: .value("Reihe", p.series))
                            .interpolationMethod(.catmullRom)
                        PointMark(x: .value("Zeitraum", p.day.noon()), y: .value("Wert", p.value))
                            .foregroundStyle(by: .value("Reihe", p.series))
                            .symbolSize(14)
                    }
                }
                .chartForegroundStyleScale(range: [color, Theme.accent, Pillar.aristotle.color, Pillar.aurelius.color])
                .chartYScale(domain: 0...(maxY ?? max(1, (points.map(\.value).max() ?? 1) * 1.1)))
                .frame(height: 170)
            }
        }
    }
}

struct DistributionSection: View {
    let title: String
    let items: [CategoryCount]

    var body: some View {
        if items.contains(where: { $0.count > 0 }) {
            Section(title) {
                Chart(items) { item in
                    BarMark(x: .value("Anzahl", item.count), y: .value("Kategorie", item.name))
                        .foregroundStyle(Theme.accent.gradient)
                        .annotation(position: .trailing) {
                            Text("\(item.count)").font(.caption2).foregroundStyle(Theme.textSecondary)
                        }
                }
                .frame(height: CGFloat(max(3, items.count)) * 28)
            }
        }
    }
}
