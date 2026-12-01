import SwiftUI
import PothosKit

// MARK: - Portfolio

struct GoalPortfolioView: View {
    @Environment(PothosStore.self) private var store
    @State private var quick: GoalEngine.Filter = .all
    @State private var areaFilter: UUID?
    @State private var pillarFilter: Pillar?
    @State private var horizonFilter: UUID?
    @State private var statusFilter: GoalStatus?
    @State private var creating = false
    @State private var query = ""

    var body: some View {
        let today = store.today
        let all = store.goals.items
        let base = GoalEngine.apply(quick, goals: all, milestones: store.milestones.items, today: today)
        let goals = base.filter(matches).sorted { $0.sortIndex < $1.sortIndex }
        let overloaded = GoalEngine.isOverloaded(all, limit: store.settings.maxHighPriorityGoals)
        List {
            Section {
                Picker("Ansicht", selection: $quick) {
                    Text("Aktiv").tag(GoalEngine.Filter.all)
                    Text("Überfällig").tag(GoalEngine.Filter.overdue)
                    Text("Gefährdet").tag(GoalEngine.Filter.atRisk)
                    Text("Ohne Schritt").tag(GoalEngine.Filter.noNextAction)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            if overloaded {
                InfoBanner(text: String(localized: "Du verfolgst gleichzeitig mehr hoch priorisierte Ziele (\(GoalEngine.highPriorityOpenGoals(all).count)) als dein Limit (\(store.settings.maxHighPriorityGoals)). Fokus ist eine strategische Entscheidung."),
                           symbol: "exclamationmark.triangle", tint: Theme.caution)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            Section {
                ForEach(goals) { goal in
                    NavigationLink { GoalDetailView(goalID: goal.id) } label: { GoalRow(goal: goal) }
                }
                .onMove { from, to in
                    var list = goals
                    list.move(fromOffsets: from, toOffset: to)
                    store.reorderGoals(list)
                }
                if goals.isEmpty {
                    EmptyHint(title: String(localized: "Keine Ziele in dieser Ansicht"), message: String(localized: "Lege ein Ziel an und verknüpfe es mit deiner Vision."), symbol: "target")
                }
            } header: {
                Text("\(goals.count) Ziele · Reihenfolge = Priorität (ziehen zum Ändern)")
            }
            Section {
                NavigationLink { GoalArchiveView() } label: {
                    Label("Archiv – abgeschlossen & verworfen (\(all.filter { $0.status.isClosed }.count))", systemImage: "archivebox")
                }
            }
        }
        .pothosBackground()
        .searchable(text: $query)
        .navigationTitle("Ziel-Portfolio")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Lebensbereich", selection: $areaFilter) {
                        Text("Alle Bereiche").tag(UUID?.none)
                        ForEach(store.activeLifeAreas) { Text($0.name).tag(UUID?.some($0.id)) }
                    }
                    Picker("Säule", selection: $pillarFilter) {
                        Text("Alle Säulen").tag(Pillar?.none)
                        ForEach(Pillar.allCases) { Text($0.label).tag(Pillar?.some($0)) }
                    }
                    Picker("Zeithorizont", selection: $horizonFilter) {
                        Text("Alle Horizonte").tag(UUID?.none)
                        ForEach(store.activeHorizons) { Text($0.name).tag(UUID?.some($0.id)) }
                    }
                    Picker("Status", selection: $statusFilter) {
                        Text("Alle Status").tag(GoalStatus?.none)
                        ForEach(GoalStatus.allCases) { Text($0.label).tag(GoalStatus?.some($0)) }
                    }
                    Button("Filter zurücksetzen") { areaFilter = nil; pillarFilter = nil; horizonFilter = nil; statusFilter = nil }
                } label: {
                    Image(systemName: hasFilter ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                }
                .accessibilityLabel("Filter")
            }
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
            ToolbarItem(placement: .topBarTrailing) {
                Button { creating = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Ziel hinzufügen")
                    .accessibilityIdentifier("addGoal")
            }
        }
        .sheet(isPresented: $creating) { NavigationStack { GoalEditorView(goal: nil) } }
    }

    private var hasFilter: Bool { areaFilter != nil || pillarFilter != nil || horizonFilter != nil || statusFilter != nil }

    private func matches(_ g: Goal) -> Bool {
        if let a = areaFilter, g.lifeAreaID != a { return false }
        if let p = pillarFilter, !g.pillars.contains(p) { return false }
        if let h = horizonFilter, g.horizonID != h { return false }
        if let st = statusFilter, g.status != st { return false }
        if !query.isEmpty && !TextSearch.matches(query, [g.title, g.details, g.nextAction]) { return false }
        return true
    }
}

/// Completed and discarded goals.
struct GoalArchiveView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let closed = store.goals.items.filter { $0.status.isClosed }
            .sorted { ($0.completedAt ?? $0.updatedAt) > ($1.completedAt ?? $1.updatedAt) }
        List {
            if closed.isEmpty {
                EmptyHint(title: String(localized: "Archiv ist leer"), message: String(localized: "Abgeschlossene und verworfene Ziele erscheinen hier."), symbol: "archivebox")
            }
            ForEach(closed) { goal in
                NavigationLink { GoalDetailView(goalID: goal.id) } label: { GoalRow(goal: goal) }
            }
        }
        .pothosBackground()
        .navigationTitle("Archiv")
    }
}

struct GoalRow: View {
    let goal: Goal
    @Environment(PothosStore.self) private var store

    var body: some View {
        let progress = store.progress(of: goal)
        let health = GoalEngine.health(of: goal, progress: progress, today: store.today, goals: store.goals.items)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(goal.title).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(NumberText.percent(progress)).font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
            }
            ProgressBar(value: progress, tint: goal.pillars.first?.color ?? Theme.accent)
            HStack(spacing: 6) {
                StatusBadge(status: goal.status)
                if let h = store.horizons.item(goal.horizonID) { Text(h.name).font(.caption2).foregroundStyle(Theme.textSecondary) }
                if health.isOverdue { Image(systemName: "clock.badge.exclamationmark").foregroundStyle(Theme.caution).accessibilityLabel("überfällig") }
                if health.lacksNextAction { Image(systemName: "questionmark.circle").foregroundStyle(Theme.textSecondary).accessibilityLabel("ohne nächsten Schritt") }
                if health.isBlocked { Image(systemName: "link").foregroundStyle(Theme.caution).accessibilityLabel("blockiert") }
                Spacer()
                ForEach(goal.pillars) { PillarBadge(pillar: $0, compact: true) }
            }
            if goal.hasNextAction {
                Text("→ \(goal.nextAction)").font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Editor

struct GoalEditorView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Goal
    @State private var cycleWarning = false
    private let isNew: Bool

    init(goal: Goal?, parentID: UUID? = nil, horizonID: UUID? = nil, title: String = "", motivation: String = "") {
        var g = goal ?? Goal()
        if goal == nil {
            g.parentID = parentID
            g.horizonID = horizonID
            g.title = title
            g.motivation = motivation
            g.startDay = .today()
        }
        _draft = State(initialValue: g)
        isNew = goal == nil
    }

    var body: some View {
        Form {
            Section("Ziel") {
                TextField("Titel", text: $draft.title, axis: .vertical).accessibilityIdentifier("goalTitle")
                LongTextField(title: String(localized: "Beschreibung"), text: $draft.details)
                LongTextField(title: String(localized: "Persönliche Motivation – warum ist mir das wichtig?"), text: $draft.motivation)
                Picker("Zieltyp", selection: $draft.type) {
                    ForEach(GoalType.allCases) { Text($0.label).tag($0) }
                }
                Picker("Status", selection: $draft.status) {
                    ForEach(GoalStatus.allCases) { Text($0.label).tag($0) }
                }
            }
            Section("Einordnung") {
                SinglePickerLink(title: String(localized: "Lebensbereich"), items: Picks.areas(store), selection: $draft.lifeAreaID)
                SinglePickerLink(title: String(localized: "Zeithorizont"), items: Picks.horizons(store), selection: $draft.horizonID)
                PillarSelector(selection: $draft.pillars)
            }
            Section {
                SinglePickerLink(title: String(localized: "Übergeordnetes Ziel"), items: Picks.goals(store, excluding: [draft.id]), selection: Binding(
                    get: { draft.parentID },
                    set: { newValue in
                        if GoalEngine.wouldCreateCycle(goalID: draft.id, newParentID: newValue, in: store.goals.items) {
                            cycleWarning = true
                        } else {
                            draft.parentID = newValue
                        }
                    }))
                MultiPickerLink(title: String(localized: "Abhängig von"), items: Picks.goals(store, excluding: [draft.id]), selection: Binding(
                    get: { draft.dependsOnIDs },
                    set: { ids in
                        draft.dependsOnIDs = ids.filter { !GoalEngine.wouldCreateDependencyCycle(goalID: draft.id, dependencyID: $0, in: store.goals.items) }
                        if draft.dependsOnIDs.count != ids.count { cycleWarning = true }
                    }))
            } header: {
                Text("Rückwärtsplanung")
            } footer: {
                Text("Verknüpfe jedes Ziel mit dem langfristigen Ziel, dem es dient – so bleibt jede tägliche Handlung auf deine Vision zurückführbar.")
            }
            Section("Zeitraum") {
                OptionalDayField(title: String(localized: "Startdatum"), day: $draft.startDay)
                OptionalDayField(title: String(localized: "Zieldatum"), day: $draft.targetDay, defaultDay: LocalDay.today().adding(months: 3))
            }
            Section {
                TextField("Messbares Erfolgskriterium", text: $draft.successCriterion, axis: .vertical)
                NumberField(title: String(localized: "Ausgangswert"), value: $draft.baselineValue, unit: draft.unit)
                NumberField(title: String(localized: "Aktueller Wert"), value: $draft.currentValue, unit: draft.unit)
                NumberField(title: String(localized: "Zielwert"), value: $draft.targetValue, unit: draft.unit)
                TextField("Einheit (z. B. Bücher, km, €)", text: $draft.unit)
                if draft.targetValue == nil {
                    VStack(alignment: .leading) {
                        Text("Manueller Fortschritt: \(NumberText.percent(draft.manualProgress))")
                        Slider(value: $draft.manualProgress, in: 0...1, step: 0.05)
                    }
                }
            } header: {
                Text("Messung")
            } footer: {
                Text("Fortschritt: Zielwert → Meilensteine → Unterziele → manuell. Bei sinkenden Zielen (z. B. Gewicht) einfach einen niedrigeren Zielwert eintragen.")
            }
            Section("Nächster konkreter Schritt") {
                TextField("Was ist die nächste Handlung?", text: $draft.nextAction, axis: .vertical)
            }
            Section("Priorisierung") {
                ScalePicker(title: String(localized: "Priorität"), value: $draft.priority)
                ScalePicker(title: String(localized: "Strategische Relevanz"), value: $draft.strategicRelevance)
                ScalePicker(title: String(localized: "Geschätzter Aufwand"), value: $draft.effort)
                DisclosureGroup("Weitere Kriterien") {
                    ScalePicker(title: String(localized: "Langfristiger Nutzen"), value: $draft.scores.longTermBenefit)
                    ScalePicker(title: String(localized: "Persönliche Bedeutung"), value: $draft.scores.personalImportance)
                    ScalePicker(title: String(localized: "Dringlichkeit"), value: $draft.scores.urgency)
                    ScalePicker(title: String(localized: "Positiver Einfluss auf andere Bereiche"), value: $draft.scores.crossAreaImpact)
                    ScalePicker(title: String(localized: "Realisierbarkeit"), value: $draft.scores.feasibility)
                }
            }
            Section("Risiken & Hindernisse") {
                LongTextField(title: String(localized: "Risiken"), text: $draft.risks)
                LongTextField(title: String(localized: "Hindernisse"), text: $draft.obstacles)
                LongTextField(title: String(localized: "Notizen"), text: $draft.notes)
            }
            Section("Verknüpfungen") {
                MultiPickerLink(title: String(localized: "Gewohnheiten"), items: Picks.habits(store), selection: $draft.habitIDs)
                MultiPickerLink(title: String(localized: "Bücher"), items: Picks.books(store), selection: $draft.bookIDs)
                MultiPickerLink(title: String(localized: "Charaktereigenschaften"), items: Picks.traits(store), selection: $draft.traitIDs)
            }
        }
        .pothosBackground()
        .navigationTitle(isNew ? "Neues Ziel" : "Ziel bearbeiten")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    draft.title = draft.title.trimmed
                    store.saveGoal(draft)
                    dismiss()
                }
                .disabled(draft.title.isBlank)
                .accessibilityIdentifier("saveGoal")
            }
        }
        .alert("Zirkuläre Verknüpfung", isPresented: $cycleWarning) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Diese Verknüpfung würde einen Kreislauf erzeugen und wurde nicht übernommen.")
        }
    }
}

// MARK: - Detail

struct GoalDetailView: View {
    let goalID: UUID
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var newMilestone = ""
    @State private var addingChild = false
    @State private var progressValue: Double?
    @State private var manualDraft: Double?
    @State private var showDelete = false

    var body: some View {
        if let goal = store.goals.item(goalID) {
            detail(goal)
        } else {
            EmptyHint(title: String(localized: "Ziel nicht gefunden"), message: String(localized: "Es wurde möglicherweise gelöscht."), symbol: "target")
        }
    }

    @ViewBuilder
    private func detail(_ goal: Goal) -> some View {
        let today = store.today
        let progress = store.progress(of: goal)
        let health = GoalEngine.health(of: goal, progress: progress, today: today, goals: store.goals.items)
        let chain = GoalEngine.ancestors(of: goal, in: store.goals.items)
        let milestones = store.milestones(for: goal.id)
        let children = store.children(of: goal.id)
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack { StatusBadge(status: goal.status); Spacer(); ForEach(goal.pillars) { PillarBadge(pillar: $0) } }
                    Text(goal.title).font(.pothosTitle).foregroundStyle(Theme.textPrimary)
                    if !goal.motivation.isBlank { QuoteBlock(text: goal.motivation) }
                    HStack(spacing: 14) {
                        ProgressRing(value: progress, label: NumberText.percent(progress)).frame(width: 64, height: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            if let h = store.horizons.item(goal.horizonID) { Label(h.name, systemImage: "calendar") }
                            if let a = store.lifeAreas.item(goal.lifeAreaID) { Label(a.name, systemImage: a.symbol) }
                            if let t = goal.targetDay { Label(Formatters.date(t), systemImage: "flag.checkered") }
                            if let e = health.expectedProgress { Text("Erwartet: \(NumberText.percent(e))").foregroundStyle(Theme.textSecondary) }
                        }
                        .font(.caption)
                    }
                }
                .listRowBackground(Color.clear)
            }
            if health.isOverdue || health.isAtRisk || health.isBlocked || health.suggestedStatus != nil {
                Section {
                    if health.isOverdue { InfoBanner(text: String(localized: "Zieldatum überschritten. Passe Datum, Umfang oder Status bewusst an."), symbol: "clock", tint: Theme.caution) }
                    if health.isAtRisk { InfoBanner(text: String(localized: "Der Fortschritt liegt deutlich unter dem zeitlich erwarteten Stand."), symbol: "exclamationmark.triangle", tint: Theme.caution) }
                    if health.isBlocked { InfoBanner(text: String(localized: "Mindestens eine Abhängigkeit ist noch nicht abgeschlossen."), symbol: "link", tint: Theme.caution) }
                    if let s = health.suggestedStatus {
                        Button("Status auf „\(s.label)“ setzen (Vorschlag)") {
                            var g = goal
                            g.status = s
                            store.saveGoal(g)
                        }
                    }
                }
                .listRowBackground(Color.clear)
            }
            if !chain.isEmpty {
                Section("Dient dem langfristigen Ziel") {
                    ForEach(chain.reversed()) { g in
                        NavigationLink { GoalDetailView(goalID: g.id) } label: {
                            Label(g.title, systemImage: "arrow.turn.left.up")
                        }
                    }
                }
            }
            Section("Nächster Schritt") {
                if goal.hasNextAction {
                    Text(goal.nextAction).font(.body.weight(.medium))
                } else {
                    Text("Kein nächster Schritt definiert.").foregroundStyle(Theme.textSecondary)
                }
                Button("Ziel als überprüft markieren") { store.markReviewed(goal) }
                if let r = goal.lastReviewedAt { Text("Zuletzt überprüft: \(Formatters.dateTime(r))").font(.caption).foregroundStyle(Theme.textSecondary) }
            }
            if goal.targetValue != nil {
                Section("Fortschritt aktualisieren") {
                    NumberField(title: String(localized: "Aktueller Wert"), value: $progressValue, unit: goal.unit)
                    Button("Übernehmen") {
                        var g = goal
                        g.currentValue = progressValue
                        store.saveGoal(g)
                    }
                    .disabled(progressValue == goal.currentValue)
                    LabeledContent("Ausgangs- → Zielwert", value: "\(NumberText.format(goal.baselineValue ?? 0)) → \(NumberText.format(goal.targetValue ?? 0)) \(goal.unit)")
                }
                .onAppear { progressValue = goal.currentValue }
            } else if milestones.isEmpty && children.isEmpty {
                Section("Fortschritt (manuell)") {
                    Slider(value: Binding(get: { manualDraft ?? goal.manualProgress }, set: { manualDraft = $0 }), in: 0...1, step: 0.05, onEditingChanged: { editing in
                        if !editing, let v = manualDraft {
                            var g = goal
                            g.manualProgress = v
                            store.saveGoal(g)
                            manualDraft = nil
                        }
                    })
                    Text(NumberText.percent(manualDraft ?? goal.manualProgress)).font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                }
            }
            Section("Meilensteine") {
                ForEach(milestones) { m in
                    MilestoneRow(milestone: m)
                }
                .onDelete { idx in
                    for i in idx { store.delete(milestones[i], label: milestones[i].title) }
                }
                HStack {
                    TextField("Neuer Meilenstein", text: $newMilestone)
                    Button("Hinzufügen") {
                        var m = Milestone()
                        m.goalID = goal.id
                        m.title = newMilestone.trimmed
                        m.sortIndex = milestones.count
                        m.targetDay = goal.targetDay
                        store.save(m)
                        newMilestone = ""
                    }
                    .disabled(newMilestone.isBlank)
                }
            }
            Section("Unterziele") {
                ForEach(children) { c in
                    NavigationLink { GoalDetailView(goalID: c.id) } label: { GoalRow(goal: c) }
                }
                Button { addingChild = true } label: { Label("Unterziel anlegen", systemImage: "plus") }
            }
            if !goal.dependsOnIDs.isEmpty {
                Section("Abhängigkeiten") {
                    ForEach(goal.dependsOnIDs.compactMap { store.goals.item($0) }) { d in
                        HStack { Text(d.title); Spacer(); StatusBadge(status: d.status) }
                    }
                }
            }
            let habits = goal.habitIDs.compactMap { store.habits.item($0) }
            let books = goal.bookIDs.compactMap { store.books.item($0) }
            if !habits.isEmpty || !books.isEmpty {
                Section("Verknüpft") {
                    ForEach(habits) { h in Label(h.name, systemImage: "checklist") }
                    ForEach(books) { b in Label(b.title, systemImage: "book") }
                }
            }
            if !goal.successCriterion.isBlank || !goal.details.isBlank || !goal.risks.isBlank || !goal.obstacles.isBlank || !goal.notes.isBlank {
                Section("Details") {
                    if !goal.successCriterion.isBlank { LabeledContent("Erfolgskriterium") { Text(goal.successCriterion) } }
                    if !goal.details.isBlank { Text(goal.details) }
                    if !goal.risks.isBlank { LabeledContent("Risiken") { Text(goal.risks) } }
                    if !goal.obstacles.isBlank { LabeledContent("Hindernisse") { Text(goal.obstacles) } }
                    if !goal.notes.isBlank { LabeledContent("Notizen") { Text(goal.notes) } }
                }
            }
            if store.settings.priorityScoringEnabled {
                Section("Priorisierungs-Score") {
                    PriorityBreakdownView(breakdown: GoalEngine.priorityScore(goal, weights: store.settings.priorityWeights))
                }
            }
            if !goal.history.isEmpty {
                Section("Historie") {
                    ForEach(goal.history.sorted { $0.date > $1.date }.prefix(40)) { c in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(GoalEngine.fieldLabel(c.field)): \(displayValue(c.oldValue)) → \(displayValue(c.newValue))").font(.subheadline)
                            Text(Formatters.dateTime(c.date)).font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
            }
            Section {
                Button("Ziel löschen", role: .destructive) { showDelete = true }
            }
        }
        .pothosBackground()
        .navigationTitle(goal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { editing = true } } }
        .sheet(isPresented: $editing) { NavigationStack { GoalEditorView(goal: goal) } }
        .sheet(isPresented: $addingChild) { NavigationStack { GoalEditorView(goal: nil, parentID: goal.id) } }
        .confirmationDialog("Ziel löschen?", isPresented: $showDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                store.deleteGoal(goal)
                dismiss()
            }
        } message: {
            Text("Meilensteine werden mitgelöscht, Unterziele bleiben erhalten. Alternativ: Status „Verworfen“ (Archiv).")
        }
    }

    private func displayValue(_ s: String) -> String {
        if let id = UUID(uuidString: s) { return store.goals.item(id)?.title ?? "–" }
        return s.isEmpty ? "–" : s
    }
}

struct MilestoneRow: View {
    let milestone: Milestone
    @Environment(PothosStore.self) private var store
    @State private var editing = false

    var body: some View {
        HStack {
            Button { store.toggleMilestone(milestone) } label: { CheckCircle(isOn: milestone.isDone, size: 22) }
                .buttonStyle(.plain)
            VStack(alignment: .leading) {
                Text(milestone.title).strikethrough(milestone.isDone)
                if let d = milestone.targetDay {
                    Text(Formatters.date(d)).font(.caption).foregroundStyle(d < store.today && !milestone.isDone ? Theme.caution : Theme.textSecondary)
                }
            }
            Spacer()
            Button { editing = true } label: { Image(systemName: "calendar") }.buttonStyle(.borderless)
        }
        .sheet(isPresented: $editing) { NavigationStack { MilestoneEditor(milestone: milestone) } }
    }
}

struct MilestoneEditor: View {
    @State var milestone: Milestone
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Titel", text: $milestone.title)
            OptionalDayField(title: String(localized: "Zieldatum"), day: $milestone.targetDay)
            Toggle("Erreicht", isOn: $milestone.isDone)
            LongTextField(title: String(localized: "Notizen"), text: $milestone.notes)
        }
        .pothosBackground()
        .navigationTitle("Meilenstein")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    if milestone.isDone && milestone.doneDay == nil { milestone.doneDay = store.today }
                    if !milestone.isDone { milestone.doneDay = nil }
                    store.save(milestone)
                    dismiss()
                }
            }
        }
    }
}

struct PriorityBreakdownView: View {
    let breakdown: PriorityBreakdown

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Score").font(.subheadline.weight(.medium))
                Spacer()
                Text("\(Int(breakdown.score.rounded())) / 100").font(.subheadline.monospacedDigit())
            }
            ForEach(breakdown.components) { c in
                HStack {
                    Text(c.label).font(.caption)
                    Spacer()
                    Text("\(c.rawValue)/5 × \(NumberText.format(c.weight))").font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                }
            }
            Text("Transparenter Vorschlag – die App ändert deine Ziele niemals selbstständig.").font(.caption2).foregroundStyle(Theme.textSecondary)
        }
    }
}

// MARK: - Roadmap, Gantt, milestones, prioritisation

struct RoadmapView: View {
    @Environment(PothosStore.self) private var store
    @State private var mode = 0
    @State private var includeClosed = false

    var body: some View {
        let goals = store.goals.items.filter { includeClosed || !$0.status.isClosed }
        let nodes = GoalEngine.tree(goals, horizons: store.horizons.items)
        VStack(spacing: 0) {
            Picker("Darstellung", selection: $mode) {
                Text("Hierarchie").tag(0)
                Text("Gantt").tag(1)
            }
            .pickerStyle(.segmented)
            .padding()
            if mode == 0 {
                List {
                    if nodes.isEmpty {
                        EmptyHint(title: String(localized: "Noch keine Roadmap"), message: String(localized: "Lege eine Vision an und verknüpfe Jahres-, Quartals- und Wochenziele als Unterziele."), symbol: "map")
                    }
                    ForEach(nodes) { node in
                        NavigationLink { GoalDetailView(goalID: node.goal.id) } label: {
                            HStack(spacing: 8) {
                                if node.depth > 0 {
                                    Image(systemName: "arrow.turn.down.right")
                                        .foregroundStyle(Theme.textSecondary)
                                        .padding(.leading, CGFloat(node.depth - 1) * 16)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(node.goal.title).font(node.depth == 0 ? .pothosHeadline : .subheadline)
                                    HStack(spacing: 6) {
                                        if let h = store.horizons.item(node.goal.horizonID) { Text(h.name) }
                                        Text(NumberText.percent(store.progress(of: node.goal)))
                                    }
                                    .font(.caption2)
                                    .foregroundStyle(Theme.textSecondary)
                                }
                            }
                        }
                    }
                    Toggle("Abgeschlossene anzeigen", isOn: $includeClosed)
                }
                .pothosBackground()
            } else {
                ScrollView {
                    let items = nodes.compactMap { node -> GanttItem? in
                        let g = node.goal
                        guard let end = g.targetDay else { return nil }
                        let start = g.startDay ?? LocalDay(g.createdAt)
                        return GanttItem(id: g.id, title: String(repeating: "  ", count: node.depth) + g.title, start: min(start, end), end: end,
                                         progress: store.progress(of: g), color: g.pillars.first?.color ?? Theme.accent, depth: node.depth,
                                         milestones: store.milestones(for: g.id).compactMap(\.targetDay))
                    }
                    if items.isEmpty {
                        EmptyHint(title: String(localized: "Keine Ziele mit Zieldatum"), message: String(localized: "Für die Gantt-Darstellung braucht ein Ziel ein Zieldatum."), symbol: "calendar")
                    } else {
                        GanttChart(items: items, today: store.today)
                            .padding(.horizontal)
                    }
                }
                .background(Theme.background)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Roadmap")
    }
}

struct MilestonesOverviewView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let today = store.today
        let openGoals = Set(store.goals.items.filter { !$0.status.isClosed }.map(\.id))
        let open = store.milestones.items.filter { !$0.isDone && openGoals.contains($0.goalID) }
            .sorted { ($0.targetDay ?? LocalDay(year: 9999, month: 1, day: 1)) < ($1.targetDay ?? LocalDay(year: 9999, month: 1, day: 1)) }
        let done = store.milestones.items.filter(\.isDone).sorted { ($0.doneDay ?? today) > ($1.doneDay ?? today) }
        List {
            Section("Offen") {
                if open.isEmpty { Text("Keine offenen Meilensteine.").foregroundStyle(Theme.textSecondary) }
                ForEach(open) { m in
                    VStack(alignment: .leading) {
                        MilestoneRow(milestone: m)
                        Text(store.goals.item(m.goalID)?.title ?? "").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            Section("Erreicht") {
                ForEach(done.prefix(50)) { m in
                    HStack {
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.accent)
                        VStack(alignment: .leading) {
                            Text(m.title)
                            Text(m.doneDay.map { Formatters.date($0) } ?? "").font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Meilensteine")
    }
}

struct PrioritizationView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let settings = store.settings
        let open = store.goals.items.filter { $0.status.isOpen || $0.status == .planned }
        let suggestion = GoalEngine.suggestedOrder(open, weights: settings.priorityWeights)
        List {
            Section {
                Toggle("Priorisierungs-Score verwenden", isOn: Binding(get: { settings.priorityScoringEnabled }, set: { v in store.updateSettings { $0.priorityScoringEnabled = v } }))
                Stepper("Limit hoch priorisierter Ziele: \(settings.maxHighPriorityGoals)", value: Binding(get: { settings.maxHighPriorityGoals }, set: { v in store.updateSettings { $0.maxHighPriorityGoals = v } }), in: 1...15)
            }
            Section {
                weight(String(localized: "Strategische Relevanz"), \.strategicRelevance)
                weight(String(localized: "Langfristiger Nutzen"), \.longTermBenefit)
                weight(String(localized: "Persönliche Bedeutung"), \.personalImportance)
                weight(String(localized: "Dringlichkeit"), \.urgency)
                weight(String(localized: "Einfluss auf andere Bereiche"), \.crossAreaImpact)
                weight(String(localized: "Realisierbarkeit"), \.feasibility)
                weight(String(localized: "Geringer Aufwand"), \.effort)
            } header: {
                Text("Gewichtungen")
            } footer: {
                Text("Gewichte 0–5. Der Score ist ein nachvollziehbarer Vorschlag; deine manuelle Reihenfolge im Portfolio bleibt maßgeblich.")
            }
            Section("Vorgeschlagene Reihenfolge") {
                ForEach(Array(suggestion.enumerated()), id: \.offset) { i, item in
                    NavigationLink { GoalDetailView(goalID: item.goal.id) } label: {
                        HStack {
                            Text("\(i + 1).").monospacedDigit().foregroundStyle(Theme.textSecondary)
                            Text(item.goal.title)
                            Spacer()
                            Text("\(Int(item.score.rounded()))").monospacedDigit().foregroundStyle(Theme.accent)
                        }
                    }
                }
                if !suggestion.isEmpty {
                    Button("Vorschlag als Portfolio-Reihenfolge übernehmen") {
                        store.reorderGoals(suggestion.map(\.goal) + store.goals.items.filter { g in !suggestion.contains { $0.goal.id == g.id } })
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Priorisierung")
    }

    private func weight(_ title: String, _ key: WritableKeyPath<PriorityWeights, Double>) -> some View {
        let value = store.settings.priorityWeights[keyPath: key]
        return Stepper("\(title): \(NumberText.format(value))", value: Binding(get: { value }, set: { v in store.updateSettings { $0.priorityWeights[keyPath: key] = v } }), in: 0...5, step: 1)
    }
}
