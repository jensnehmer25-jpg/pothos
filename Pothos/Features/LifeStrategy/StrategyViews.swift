import SwiftUI
import PothosKit

/// Hub of the "Strategie" tab.
struct StrategyView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let open = store.goals.items.filter { $0.status.isOpen }
        let dueDecisions = store.decisions.items.filter { $0.review == nil && ($0.reviewDay.map { $0 <= store.today } ?? false) }.count
        NavigationStack {
            List {
                Section {
                    NavigationLink { VisionTimelineView() } label: {
                        HubRow(title: String(localized: "Lebensvision & Future Self"), subtitle: String(localized: "Zeithorizonte von heute bis zur Lebensvision"), symbol: "sparkles", tint: Pillar.alexander.color)
                    }
                    NavigationLink { CompareSelfView() } label: {
                        HubRow(title: String(localized: "Current Self → Future Self"), subtitle: String(localized: "Was ist noch erforderlich?"), symbol: "arrow.left.arrow.right", tint: Pillar.alexander.color)
                    }
                } header: { Text("Vision") }
                Section {
                    NavigationLink { GoalPortfolioView() } label: {
                        HubRow(title: String(localized: "Ziel-Portfolio"), subtitle: String(localized: "\(open.count) aktive Ziele"), symbol: "target")
                    }
                    .accessibilityIdentifier("goalPortfolioLink")
                    NavigationLink { RoadmapView() } label: {
                        HubRow(title: String(localized: "Strategische Roadmap"), subtitle: String(localized: "Rückwärtsplanung · Hierarchie · Gantt"), symbol: "map")
                    }
                    NavigationLink { MilestonesOverviewView() } label: {
                        HubRow(title: String(localized: "Meilensteine"), subtitle: String(localized: "Offen und erreicht"), symbol: "flag.checkered")
                    }
                    NavigationLink { PrioritizationView() } label: {
                        HubRow(title: String(localized: "Priorisierung"), subtitle: String(localized: "Gewichtetes Scoring & Vorschläge"), symbol: "slider.horizontal.3")
                    }
                } header: { Text("Ziele") }
                Section {
                    NavigationLink { IdentityView() } label: {
                        HubRow(title: String(localized: "Identität"), subtitle: String(localized: "Wer bin ich – wer will ich werden?"), symbol: "person.crop.circle", tint: Pillar.aristotle.color)
                    }
                    NavigationLink { ValuesView() } label: {
                        HubRow(title: String(localized: "Persönliche Werte"), subtitle: String(localized: "\(store.selectedValues.count) ausgewählt"), symbol: "diamond", tint: Pillar.aristotle.color)
                    }
                    NavigationLink { ManifestoView() } label: {
                        HubRow(title: String(localized: "Manifest"), subtitle: String(localized: "Dein persönliches Bekenntnis"), symbol: "scroll", tint: Pillar.aristotle.color)
                    }
                    NavigationLink { LifeAreasView() } label: {
                        HubRow(title: String(localized: "Lebensbereiche"), subtitle: String(localized: "Gewichtung und Struktur"), symbol: "square.grid.3x3", tint: Pillar.aristotle.color)
                    }
                    NavigationLink { HorizonsView() } label: {
                        HubRow(title: String(localized: "Zeithorizonte"), subtitle: String(localized: "Von der Lebensvision bis zum Tag"), symbol: "hourglass", tint: Pillar.aristotle.color)
                    }
                } header: { Text("Fundament") }
                Section {
                    NavigationLink { CareerView() } label: {
                        HubRow(title: String(localized: "Karriere & Führung"), subtitle: String(localized: "Kompetenzen, Erfolge, Weiterbildung"), symbol: "briefcase", tint: Pillar.machiavelli.color)
                    }
                    NavigationLink { DecisionsView() } label: {
                        HubRow(title: String(localized: "Entscheidungsjournal"), subtitle: String(localized: "Strategisch und rational entscheiden"), symbol: "arrow.triangle.branch", tint: Pillar.machiavelli.color,
                               badge: dueDecisions > 0 ? "\(dueDecisions)" : nil)
                    }
                    NavigationLink { FinanceView() } label: {
                        HubRow(title: String(localized: "Finanzielle Unabhängigkeit"), subtitle: String(localized: "Ziele, Vermögen, Szenarien"), symbol: "chart.line.uptrend.xyaxis", tint: Pillar.machiavelli.color)
                    }
                } header: { Text("Domänen") }
            }
            .pothosBackground()
            .navigationTitle("Strategie")
        }
    }
}

// MARK: - Vision timeline

struct VisionTimelineView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let birth = store.profile.birthDate
        let today = store.today
        let horizons = store.activeHorizons.filter { ($0.daysAhead ?? Int.max) >= 300 }.reversed()
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                TimelineNode(title: String(localized: "Heute – Current Self"), subtitle: birth.map { String(localized: "Alter \(today.age(since: $0)) · \(String(today.year))") } ?? String(today.year),
                             statement: store.vision(for: nil)?.statement ?? "", isFirst: true, isLast: false) {
                    FutureSelfEditorView(horizonID: nil)
                }
                ForEach(Array(horizons.enumerated()), id: \.element.id) { index, h in
                    let target = h.daysAhead.map { today.adding(days: $0) }
                    let subtitle: String = {
                        guard let target else { return String(localized: "Lebenslang") }
                        if let birth { return String(localized: "\(String(target.year)) · Alter \(target.age(since: birth))") }
                        return String(target.year)
                    }()
                    TimelineNode(title: h.name, subtitle: subtitle, statement: store.vision(for: h.id)?.statement ?? "",
                                 isFirst: false, isLast: index == horizons.count - 1) {
                        FutureSelfEditorView(horizonID: h.id)
                    }
                }
            }
            .padding(16)
            if birth == nil {
                InfoBanner(text: String(localized: "Hinterlege dein Geburtsdatum in den Einstellungen, um dein Alter je Zeithorizont zu sehen."))
                    .padding(.horizontal, 16)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Future Self")
    }
}

struct TimelineNode<Destination: View>: View {
    let title: String
    let subtitle: String
    let statement: String
    let isFirst: Bool
    let isLast: Bool
    @ViewBuilder var destination: () -> Destination

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 0) {
                    Rectangle().fill(isFirst ? Color.clear : Theme.accent.opacity(0.5)).frame(width: 2, height: 14)
                    Circle().fill(Theme.accent).frame(width: 12, height: 12)
                    Rectangle().fill(isLast ? Color.clear : Theme.accent.opacity(0.5)).frame(width: 2).frame(maxHeight: .infinity)
                }
                .frame(width: 14)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.pothosHeadline).foregroundStyle(Theme.textPrimary)
                    Text(subtitle).font(.caption).foregroundStyle(Theme.accent)
                    Text(statement.isBlank ? String(localized: "Noch nicht beschrieben – tippe, um dein zukünftiges Ich zu formulieren.") : statement)
                        .font(statement.isBlank ? .subheadline : .pothosQuote)
                        .foregroundStyle(statement.isBlank ? Theme.textSecondary : Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(4)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.bottom, 12)
            }
        }
        .buttonStyle(.plain)
    }
}

struct FutureSelfEditorView: View {
    let horizonID: UUID?
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = VisionEntry()
    @State private var loaded = false
    @State private var addingGoal = false

    var body: some View {
        let horizon = store.horizons.item(horizonID)
        let linkedGoals = store.goals.items.filter { $0.horizonID == horizonID && horizonID != nil && !$0.status.isClosed }
        Form {
            Section {
                LongTextField(title: horizon == nil ? String(localized: "Wer bin ich heute?") : String(localized: "Vision in wenigen Sätzen"), text: $draft.statement, minLines: 4)
            } header: {
                Text(horizon == nil ? "Current Self" : "Vision")
            } footer: {
                Text(horizon == nil ? "Beschreibe ehrlich deinen heutigen Stand – er ist der Ausgangspunkt jeder Strategie." : "Beschreibe dein zukünftiges Ich so konkret, dass du es dir vorstellen kannst.")
            }
            QuestionFields(questions: QuestionCatalog.futureSelf, answers: $draft.answers)
            Section {
                ForEach(store.activeLifeAreas) { area in
                    VStack(alignment: .leading) {
                        Label(area.name, systemImage: area.symbol).font(.subheadline.weight(.medium))
                        TextField(area.details, text: $draft.areaVisions.key(area.id.uuidString), axis: .vertical)
                    }
                }
            } header: {
                Text("Nach Lebensbereichen")
            }
            if horizonID != nil {
                Section("Ziele dieses Horizonts") {
                    ForEach(linkedGoals) { g in
                        NavigationLink { GoalDetailView(goalID: g.id) } label: { GoalRow(goal: g) }
                    }
                    Button { addingGoal = true } label: { Label("Ziel für diesen Horizont anlegen", systemImage: "plus") }
                }
            }
            if !draft.versions.isEmpty {
                Section("Frühere Fassungen") {
                    ForEach(draft.versions.sorted { $0.date > $1.date }) { v in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(Formatters.dateTime(v.date)).font(.caption).foregroundStyle(Theme.textSecondary)
                            Text(v.text).font(.subheadline)
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle(horizon?.name ?? String(localized: "Current Self"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    draft.horizonID = horizonID
                    store.saveVision(draft)
                    dismiss()
                }
            }
        }
        .sheet(isPresented: $addingGoal) { NavigationStack { GoalEditorView(goal: nil, horizonID: horizonID) } }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            draft = store.vision(for: horizonID) ?? {
                var v = VisionEntry()
                v.horizonID = horizonID
                return v
            }()
        }
    }
}

struct CompareSelfView: View {
    @Environment(PothosStore.self) private var store
    @State private var horizonID: UUID?
    @State private var gapDraft: [String: String] = [:]

    var body: some View {
        let horizons = store.activeHorizons.filter { ($0.daysAhead ?? Int.max) >= 300 }
        let current = store.vision(for: nil)
        let future = horizonID.flatMap { store.vision(for: $0) }
        List {
            Section {
                Picker("Zukunftshorizont", selection: $horizonID) {
                    Text("Bitte wählen").tag(UUID?.none)
                    ForEach(horizons) { Text($0.name).tag(UUID?.some($0.id)) }
                }
            } footer: {
                Text("Halte zu jeder Frage fest, welche Fähigkeiten, Ressourcen, Gewohnheiten und Entscheidungen noch erforderlich sind.")
            }
            if horizonID != nil {
                ForEach(QuestionCatalog.futureSelf) { q in
                    Section(q.prompt.text) {
                        CompareRow(label: String(localized: "Heute"), text: current?.answers[q.key] ?? "")
                        CompareRow(label: String(localized: "Zukunft"), text: future?.answers[q.key] ?? "")
                        TextField("Was ist noch erforderlich?", text: $gapDraft.key("gap_" + q.key), axis: .vertical)
                            .font(.subheadline)
                    }
                }
                Section {
                    Button("Lücken-Analyse sichern") { saveGaps() }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Current → Future")
        .onChange(of: horizonID) { _, newValue in
            gapDraft = newValue.flatMap { store.vision(for: $0) }?.answers.filter { $0.key.hasPrefix("gap_") } ?? [:]
        }
        .onAppear {
            if horizonID == nil { horizonID = store.horizon(key: "y10")?.id ?? horizons.first?.id }
        }
        .onDisappear { saveGaps() }
    }

    private func saveGaps() {
        guard let horizonID else { return }
        var entry = store.vision(for: horizonID) ?? {
            var v = VisionEntry()
            v.horizonID = horizonID
            return v
        }()
        var changed = false
        for (k, v) in gapDraft where entry.answers[k] != v {
            entry.answers[k] = v
            changed = true
        }
        if changed { store.saveVision(entry) }
    }
}

struct CompareRow: View {
    let label: String
    let text: String

    var body: some View {
        HStack(alignment: .top) {
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent).frame(width: 64, alignment: .leading)
            Text(text.isBlank ? "–" : text).font(.subheadline).foregroundStyle(text.isBlank ? Theme.textSecondary : Theme.textPrimary)
        }
    }
}

// MARK: - Identity

struct IdentityView: View {
    @Environment(PothosStore.self) private var store
    @State private var answers: [String: String] = [:]
    @State private var note = ""
    @State private var loaded = false
    @State private var savedFeedback = false

    var body: some View {
        Form {
            Section {
                Text("Deine Antworten werden versioniert. So kannst du später nachvollziehen, wie sich deine Identität und dein Weltbild verändert haben.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            QuestionFields(questions: QuestionCatalog.identity, answers: $answers)
            Section("Anlass der Änderung (optional)") {
                TextField("z. B. neue Lebensphase, Erkenntnis aus einem Buch …", text: $note, axis: .vertical)
            }
            Section {
                Button("Neue Fassung sichern") {
                    store.saveIdentity(answers: answers, note: note)
                    note = ""
                    savedFeedback = true
                }
                NavigationLink("Versionsverlauf (\(store.identitySnapshots.items.count))") { IdentityHistoryView() }
            }
        }
        .pothosBackground()
        .navigationTitle("Identität")
        .sensoryFeedback(.success, trigger: savedFeedback)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            answers = store.currentIdentity?.answers ?? [:]
        }
    }
}

struct IdentityHistoryView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        List {
            ForEach(store.identityHistory) { snapshot in
                Section {
                    if !snapshot.note.isBlank { Text(snapshot.note).font(.subheadline.italic()) }
                    AnswerList(questions: QuestionCatalog.identity, answers: snapshot.answers)
                } header: {
                    Text(Formatters.dateTime(snapshot.createdAt))
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Verlauf")
    }
}

// MARK: - Values

struct ValuesView: View {
    @Environment(PothosStore.self) private var store
    @State private var newValue = ""
    @State private var editing: PersonalValue?

    var body: some View {
        let selected = store.selectedValues
        let available = store.values.items.filter { !$0.isSelected }.sorted { $0.name < $1.name }
        List {
            Section {
                ForEach(selected) { v in
                    Button { editing = v } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(v.name).font(.pothosHeadline).foregroundStyle(Theme.textPrimary)
                            Text(v.meaning.isBlank ? String(localized: "Was bedeutet dieser Wert für mich? (tippen)") : v.meaning)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
                .onMove { from, to in
                    var list = selected
                    list.move(fromOffsets: from, toOffset: to)
                    store.reorderValues(list)
                }
                .onDelete { idx in
                    for i in idx { var v = selected[i]; v.isSelected = false; store.saveValue(v) }
                }
            } header: {
                Text("Meine Werte (\(selected.count)) – nach Wichtigkeit")
            } footer: {
                Text(selected.count < 5 ? "Wähle fünf bis zehn Werte aus, die dein Handeln leiten sollen." : (selected.count > 10 ? "Mehr als zehn Werte verlieren an Orientierungskraft. Überlege, welche wirklich zentral sind." : "Ziehe zum Priorisieren."))
            }
            Section("Auswählen") {
                ForEach(available) { v in
                    Button {
                        var x = v
                        x.isSelected = true
                        store.saveValue(x)
                    } label: {
                        Label(v.name, systemImage: "plus.circle").foregroundStyle(Theme.textPrimary)
                    }
                }
                HStack {
                    TextField("Eigener Wert", text: $newValue)
                    Button("Hinzufügen") {
                        var v = PersonalValue()
                        v.name = newValue.trimmed
                        v.isCustom = true
                        v.isSelected = true
                        store.saveValue(v)
                        newValue = ""
                    }
                    .disabled(newValue.isBlank)
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Werte")
        .toolbar { EditButton() }
        .sheet(item: $editing) { v in NavigationStack { ValueEditor(value: v) } }
    }
}

struct ValueEditor: View {
    @State var value: PersonalValue
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Wert", text: $value.name)
            Section("Was bedeutet dieser Wert für mich?") {
                LongTextField(title: String(localized: "Bedeutung"), text: $value.meaning, minLines: 4)
            }
            if !value.history.isEmpty {
                Section("Verlauf") {
                    ForEach(value.history.sorted { $0.date > $1.date }) { c in
                        VStack(alignment: .leading) {
                            Text(Formatters.dateTime(c.date)).font(.caption).foregroundStyle(Theme.textSecondary)
                            Text(c.field == "meaning" ? c.oldValue : "\(c.oldValue) → \(c.newValue)").font(.subheadline)
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle(value.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.saveValue(value); dismiss() } }
        }
    }
}

// MARK: - Manifesto

struct ManifestoView: View {
    @Environment(PothosStore.self) private var store
    @State private var text = ""
    @State private var show = true
    @State private var loaded = false

    var body: some View {
        Form {
            Section {
                TextEditor(text: $text)
                    .font(.pothosQuote)
                    .frame(minHeight: 320)
                    .accessibilityIdentifier("manifestoEditor")
            } footer: {
                Text("Ein Gedanke pro Absatz. Formuliere in der Ich-Form und im Präsens.")
            }
            Section {
                Toggle("Täglich im Dashboard anzeigen", isOn: $show)
                if text.isBlank {
                    Button("Startentwurf einfügen") { text = SeedCatalog.manifestoDraft.text }
                }
                Button("Sichern") { store.saveManifesto(text: text, showOnDashboard: show) }
                    .disabled(text == (store.manifesto?.text ?? "") && show == (store.manifesto?.showOnDashboard ?? true))
            }
            if let versions = store.manifesto?.versions, !versions.isEmpty {
                Section("Frühere Fassungen") {
                    ForEach(versions.sorted { $0.date > $1.date }) { v in
                        DisclosureGroup(Formatters.dateTime(v.date)) {
                            Text(v.text).font(.subheadline)
                            Button("Diese Fassung wiederherstellen") { text = v.text }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Manifest")
        .onAppear {
            guard !loaded else { return }
            loaded = true
            text = store.manifesto?.text ?? ""
            show = store.manifesto?.showOnDashboard ?? true
        }
        .onDisappear {
            if text != (store.manifesto?.text ?? "") || show != (store.manifesto?.showOnDashboard ?? true) {
                store.saveManifesto(text: text, showOnDashboard: show)
            }
        }
    }
}

// MARK: - Life areas & horizons

struct LifeAreasView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: LifeArea?

    var body: some View {
        let areas = store.lifeAreas.items.sorted { $0.sortIndex < $1.sortIndex }
        List {
            Section {
                ForEach(areas) { a in
                    Button { editing = a } label: {
                        HStack {
                            Image(systemName: a.symbol).foregroundStyle(Theme.accent).frame(width: 28)
                            VStack(alignment: .leading) {
                                Text(a.name).foregroundStyle(a.isArchived ? Theme.textSecondary : Theme.textPrimary)
                                Text(a.details).font(.caption).foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            Text(String(repeating: "●", count: a.weight)).font(.caption2).foregroundStyle(Theme.accent)
                        }
                    }
                }
                .onMove { from, to in
                    var list = areas
                    list.move(fromOffsets: from, toOffset: to)
                    store.save(list.enumerated().map { i, a in var x = a; x.sortIndex = i; return x })
                }
            } footer: {
                Text("Gewichtung 1–5 = persönliche Bedeutung. Archivierte Bereiche bleiben in der Historie erhalten.")
            }
            Button { editing = { var a = LifeArea(); a.sortIndex = areas.count; return a }() } label: { Label("Bereich hinzufügen", systemImage: "plus") }
        }
        .pothosBackground()
        .navigationTitle("Lebensbereiche")
        .toolbar { EditButton() }
        .sheet(item: $editing) { a in NavigationStack { LifeAreaEditor(area: a) } }
    }
}

struct LifeAreaEditor: View {
    @State var area: LifeArea
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    private let symbols = ["building.columns", "briefcase", "book", "chart.line.uptrend.xyaxis", "heart", "person.2", "network", "sun.max", "globe.europe.africa", "tree", "star", "house", "paintbrush", "music.note", "leaf", "flame"]

    var body: some View {
        Form {
            TextField("Name", text: $area.name)
            TextField("Beschreibung", text: $area.details, axis: .vertical)
            Stepper("Gewichtung: \(area.weight)", value: $area.weight, in: 1...5)
            Picker("Symbol", selection: $area.symbol) {
                ForEach(symbols, id: \.self) { Image(systemName: $0).tag($0) }
            }
            .pickerStyle(.navigationLink)
            Toggle("Archiviert", isOn: $area.isArchived)
        }
        .pothosBackground()
        .navigationTitle(area.name.isEmpty ? String(localized: "Neuer Bereich") : area.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(area); dismiss() }.disabled(area.name.isBlank) }
        }
    }
}

struct HorizonsView: View {
    @Environment(PothosStore.self) private var store
    @State private var name = ""
    @State private var months = 24

    var body: some View {
        let horizons = store.horizons.items.sorted { $0.sortIndex < $1.sortIndex }
        List {
            Section {
                ForEach(horizons) { h in
                    HStack {
                        Text(h.name).foregroundStyle(h.isArchived ? Theme.textSecondary : Theme.textPrimary)
                        Spacer()
                        Text(h.daysAhead.map { $0 >= 365 ? String(localized: "\(Int((Double($0) / 365.25).rounded())) J.") : String(localized: "\($0) T.") } ?? "∞")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .swipeActions {
                        Button(h.isArchived ? "Aktivieren" : "Archivieren") { var x = h; x.isArchived.toggle(); store.save(x) }
                    }
                }
            } footer: {
                Text("Zeithorizonte strukturieren Visionen und Ziele. Eigene Horizonte (z. B. 2 Jahre) kannst du ergänzen.")
            }
            Section("Eigener Horizont") {
                TextField("Name (z. B. 2-Jahres-Ziele)", text: $name)
                Stepper("Länge: \(months) Monate", value: $months, in: 1...600)
                Button("Hinzufügen") {
                    var h = Horizon()
                    h.name = name.trimmed
                    h.daysAhead = Int(Double(months) * 30.44)
                    let sorted = horizons.sorted { ($0.daysAhead ?? Int.max) > ($1.daysAhead ?? Int.max) }
                    let before = sorted.last { ($0.daysAhead ?? Int.max) > (h.daysAhead ?? 0) }
                    h.sortIndex = (before?.sortIndex ?? 0) + 5
                    store.save(h)
                    name = ""
                }
                .disabled(name.isBlank)
            }
        }
        .pothosBackground()
        .navigationTitle("Zeithorizonte")
    }
}
