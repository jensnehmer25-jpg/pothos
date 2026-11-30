import SwiftUI
import PothosKit

struct ReviewsView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        List {
            ForEach(ReviewKind.allCases) { kind in
                let period = ReviewEngine.suggestedPeriod(kind, store: store)
                let done = store.review(kind: kind, periodStart: period.start)?.completedAt != nil
                let due = ReviewEngine.isDue(kind, store: store)
                let history = store.reviews.items.filter { $0.kind == kind }.sorted { $0.periodStart > $1.periodStart }
                Section {
                    NavigationLink { ReviewEditorView(kind: kind, period: period) } label: {
                        HubRow(title: "\(kind.label) · \(ReviewEngine.title(kind, period: period))",
                               subtitle: done ? String(localized: "Abgeschlossen") : (due ? String(localized: "Jetzt fällig") : String(localized: "Offen")),
                               symbol: kind.symbol, badge: due ? "!" : nil)
                    }
                    ForEach(history.filter { $0.periodStart != period.start }.prefix(6)) { r in
                        NavigationLink { ReviewEditorView(kind: kind, period: r.period) } label: {
                            HStack {
                                Text(ReviewEngine.title(kind, period: r.period))
                                Spacer()
                                if r.completedAt != nil { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.positive) }
                            }
                            .font(.subheadline)
                        }
                    }
                } header: {
                    Text(kind.label)
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Reviews")
    }
}

/// Generic review editor with aggregated statistics, questions and priorities.
struct ReviewEditorView: View {
    let kind: ReviewKind
    let period: DayRange
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var review = Review()
    @State private var priorities: [String] = ["", "", ""]
    @State private var loaded = false
    @State private var exportFile: ShareFile?
    @State private var completed = false

    var body: some View {
        let stats = ReviewEngine.stats(store: store, range: period)
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(ReviewEngine.title(kind, period: period)).font(.pothosTitle3)
                    Text("\(Formatters.date(period.start)) – \(Formatters.date(period.end))").font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            Section("Automatisch aggregiert") {
                ForEach(stats) { s in LabeledContent(s.label, value: s.value) }
            }
            if kind == .quarterly {
                QuarterlyContext()
            }
            QuestionFields(questions: QuestionCatalog.review(kind), answers: $review.answers)
            Section {
                ForEach(priorities.indices, id: \.self) { i in
                    TextField(String(localized: "Priorität \(i + 1)"), text: $priorities[i])
                }
                if priorities.count < 5 { Button("Weitere Priorität") { priorities.append("") } }
            } header: {
                Text(priorityHeader)
            }
            Section {
                Button(review.completedAt == nil ? "Review abschließen" : "Änderungen sichern") { save(complete: true) }
                    .fontWeight(.semibold)
                Button("Entwurf sichern") { save(complete: false) }
                Button("Als Markdown exportieren") {
                    save(complete: false)
                    exportFile = (try? TempFiles.write(MarkdownExport.review(review, questions: QuestionCatalog.review(kind)), name: "pothos-\(kind.rawValue)-\(period.start.string).md")).map { ShareFile(url: $0) }
                }
                if kind == .annual {
                    NavigationLink("Jahresbericht ansehen") { AnnualReportView(year: period.start.year) }
                }
            }
        }
        .pothosBackground()
        .navigationTitle(kind.label)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: completed)
        .sheet(item: $exportFile) { f in ActivityView(items: [f.url]) }
        .onAppear(perform: load)
    }

    private var priorityHeader: String {
        switch kind {
        case .weekly: return String(localized: "3–5 Prioritäten für die nächste Woche")
        case .monthly: return String(localized: "Neue Monatsprioritäten")
        case .quarterly: return String(localized: "Ziele für das nächste Quartal")
        case .annual: return String(localized: "Strategische Ziele für das kommende Jahr")
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let existing = store.review(kind: kind, periodStart: period.start) {
            review = existing
            priorities = existing.priorities + Array(repeating: "", count: max(0, 3 - existing.priorities.count))
        } else {
            review = Review()
            review.kind = kind
            review.periodStart = period.start
            review.periodEnd = period.end
        }
    }

    private func save(complete: Bool) {
        review.kind = kind
        review.periodStart = period.start
        review.periodEnd = period.end
        review.priorities = priorities.map(\.trimmed).filter { !$0.isEmpty }
        var snapshot: [String: String] = [:]
        for s in ReviewEngine.stats(store: store, range: period) { snapshot[s.label] = s.value }
        review.stats = snapshot
        if complete && review.completedAt == nil { review.completedAt = Date() }
        store.saveReview(review)
        if complete {
            if kind == .weekly, let habit = store.habits.items.first(where: { $0.templateKey == "goalReview" && !$0.isArchived }),
               store.habitLog(habitID: habit.id, day: store.today) == nil {
                store.setHabitValue(habit, day: store.today, value: 1)
            }
            completed = true
            dismiss()
        }
    }
}

/// Current goal portfolio as context for the quarterly strategy review.
struct QuarterlyContext: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let open = store.goals.items.filter { $0.status.isOpen || $0.status == .paused }.sorted { $0.sortIndex < $1.sortIndex }
        Section {
            ForEach(open.prefix(12)) { g in
                HStack {
                    Text(g.title).font(.subheadline)
                    Spacer()
                    Text(NumberText.percent(store.progress(of: g))).font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                    StatusBadge(status: g.status)
                }
            }
        } header: {
            Text("Goal Portfolio")
        } footer: {
            Text("Entscheide bewusst: fortsetzen, anpassen oder einstellen. Statusänderungen nimmst du im Ziel selbst vor.")
        }
    }
}

// MARK: - Annual report

struct AnnualReportView: View {
    let year: Int
    @Environment(PothosStore.self) private var store
    @State private var exportFile: ShareFile?
    @State private var exportError: String?

    var body: some View {
        let report = AnnualReportBuilder.build(store: store, year: year)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("PÓTHOS").font(.pothosCaption).tracking(4).foregroundStyle(Theme.accent)
                    Text("Jahresbericht \(String(year))").font(.pothosDisplay)
                    Rectangle().fill(Theme.accent).frame(height: 1)
                    if !report.name.isBlank { Text(report.name).font(.pothosQuote).foregroundStyle(Theme.textSecondary) }
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(report.kpis) { k in StatTile(title: k.label, value: k.value) }
                }
                ForEach(report.sections) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(section.title).font(.pothosTitle3)
                        Rectangle().fill(Theme.border).frame(height: 0.5)
                        if !section.text.isBlank { Text(section.text).font(.subheadline) }
                        if section.lines.isEmpty && section.text.isBlank {
                            Text("Keine Daten in diesem Jahr.").font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                        ForEach(section.lines) { line in
                            HStack(alignment: .firstTextBaseline) {
                                Text("▪︎").foregroundStyle(Theme.accent)
                                VStack(alignment: .leading) {
                                    Text(line.title).font(.subheadline.weight(.medium))
                                    if !line.detail.isBlank { Text(line.detail).font(.caption).foregroundStyle(Theme.textSecondary) }
                                }
                            }
                        }
                    }
                }
                Text("Subjektive Selbsteinschätzungen und dokumentierte Aktivitäten – keine wissenschaftliche Messung.")
                    .font(.caption2).foregroundStyle(Theme.textSecondary)
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(String(year))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button { export(pdf: true, report: report) } label: { Label("Als PDF exportieren", systemImage: "doc.richtext") }
                    Button { export(pdf: false, report: report) } label: { Label("Als Markdown exportieren", systemImage: "doc.plaintext") }
                    NavigationLink { ReviewEditorView(kind: .annual, period: .year(containing: LocalDay(year: year, month: 1, day: 1))) } label: {
                        Label("Jahresreview bearbeiten", systemImage: "square.and.pencil")
                    }
                } label: { Image(systemName: "square.and.arrow.up") }
            }
        }
        .sheet(item: $exportFile) { f in ActivityView(items: [f.url]) }
        .alert("Export fehlgeschlagen", isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(exportError ?? "") }
    }

    private func export(pdf: Bool, report: AnnualReport) {
        do {
            let url: URL
            if pdf {
                url = try TempFiles.write(PDFReportRenderer.annualReport(report), name: "PÓTHOS-Jahresbericht-\(year).pdf")
            } else {
                url = try TempFiles.write(MarkdownExport.annualReport(report), name: "pothos-jahresbericht-\(year).md")
            }
            exportFile = ShareFile(url: url)
        } catch {
            exportError = error.localizedDescription
        }
    }
}
