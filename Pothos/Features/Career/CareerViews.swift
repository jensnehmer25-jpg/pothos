import SwiftUI
import Charts
import PothosKit

struct CareerView: View {
    @Environment(PothosStore.self) private var store
    @State private var segment = 0

    var body: some View {
        VStack(spacing: 0) {
            Picker("Bereich", selection: $segment) {
                Text("Profil").tag(0)
                Text("Kompetenzen").tag(1)
                Text("Erfolge").tag(2)
                Text("Weiterbildung").tag(3)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            switch segment {
            case 0: CareerProfileView()
            case 1: CompetencyMatrixView()
            case 2: AchievementsView()
            default: CredentialsView()
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Karriere & Führung")
    }
}

struct CareerProfileView: View {
    @Environment(PothosStore.self) private var store
    @State private var answers: [String: String] = [:]
    @State private var loaded = false

    var body: some View {
        let careerGoals = store.goals.items.filter { g in
            g.status.isOpen && store.lifeAreas.item(g.lifeAreaID)?.key == "career"
        }
        Form {
            QuestionFields(questions: QuestionCatalog.career, answers: $answers)
            Section("Berufliche Ziele") {
                if careerGoals.isEmpty { Text("Keine aktiven Ziele im Lebensbereich Karriere.").foregroundStyle(Theme.textSecondary) }
                ForEach(careerGoals) { g in
                    NavigationLink { GoalDetailView(goalID: g.id) } label: { GoalRow(goal: g) }
                }
            }
            Section {
                Button("Sichern") { save() }
            }
        }
        .pothosBackground()
        .onAppear {
            guard !loaded else { return }
            loaded = true
            answers = store.profile.careerAnswers
            if (answers["currentPosition"] ?? "").isBlank { answers["currentPosition"] = store.profile.currentPosition }
        }
        .onDisappear(perform: save)
    }

    private func save() {
        guard loaded, answers != store.profile.careerAnswers else { return }
        let a = answers
        store.updateProfile { p in
            p.careerAnswers = a
            if let pos = a["currentPosition"], !pos.isBlank { p.currentPosition = pos }
        }
    }
}

struct CompetencyMatrixView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: Competency?

    var body: some View {
        let comps = store.competencies.items.sorted { $0.sortIndex < $1.sortIndex }
        let assessed = comps.filter { $0.currentLevel > 0 || $0.targetLevel > 0 }
        List {
            if assessed.count >= 3 {
                Section {
                    RadarChart(axes: assessed.map(\.name),
                               series: [RadarSeries(id: "cur", label: String(localized: "Aktuell"), values: assessed.map { Double($0.currentLevel) }, color: Theme.accent),
                                        RadarSeries(id: "tgt", label: String(localized: "Angestrebt"), values: assessed.map { Double($0.targetLevel) }, color: Pillar.machiavelli.color, dashed: true)],
                               maxValue: 5)
                        .frame(minHeight: 300)
                }
            }
            Section {
                ForEach(comps) { c in
                    Button { editing = c } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(c.name).foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Text(c.currentLevel == 0 ? "–" : "\(c.currentLevel)").monospacedDigit()
                                Text("→ \(c.targetLevel == 0 ? "–" : "\(c.targetLevel)")").monospacedDigit().foregroundStyle(Theme.textSecondary)
                            }
                            LevelBar(current: c.currentLevel, target: c.targetLevel)
                            Text(c.category).font(.caption2).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
                Button { editing = { var c = Competency(); c.sortIndex = comps.count; return c }() } label: { Label("Kompetenz hinzufügen", systemImage: "plus") }
            } footer: {
                Text("Stufen 1–5 (1 = Grundlagen, 5 = Expertise). 0 = noch nicht bewertet.")
            }
        }
        .pothosBackground()
        .sheet(item: $editing) { c in NavigationStack { CompetencyEditor(competency: c) } }
    }
}

struct LevelBar: View {
    let current: Int
    let target: Int
    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...5, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(i <= current ? Theme.accent : (i <= target ? Theme.accent.opacity(0.25) : Theme.border.opacity(0.5)))
                    .frame(height: 6)
            }
        }
    }
}

struct CompetencyEditor: View {
    @State var competency: Competency
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                TextField("Kompetenz", text: $competency.name)
                TextField("Kategorie", text: $competency.category)
                Stepper("Aktuelles Niveau: \(competency.currentLevel)", value: $competency.currentLevel, in: 0...5)
                Stepper("Angestrebtes Niveau: \(competency.targetLevel)", value: $competency.targetLevel, in: 0...5)
            }
            Section("Konkrete Nachweise") { LongTextField(title: String(localized: "Nachweise"), text: $competency.evidence) }
            Section("Entwicklungsmaßnahmen") { LongTextField(title: String(localized: "Maßnahmen"), text: $competency.measures) }
            Section("Relevante Literatur") {
                LongTextField(title: String(localized: "Literatur"), text: $competency.literature)
                MultiPickerLink(title: String(localized: "Bücher aus der Bibliothek"), items: Picks.books(store), selection: $competency.bookIDs)
            }
            Section("Praktische Anwendung") { LongTextField(title: String(localized: "Anwendungsmöglichkeiten"), text: $competency.applications) }
            if competency.history.count > 1 {
                Section("Fortschrittsverlauf") {
                    Chart(competency.history) { h in
                        LineMark(x: .value("Datum", h.day.noon()), y: .value("Niveau", h.level))
                        PointMark(x: .value("Datum", h.day.noon()), y: .value("Niveau", h.level))
                    }
                    .chartYScale(domain: 0...5)
                    .frame(height: 120)
                }
            }
        }
        .pothosBackground()
        .navigationTitle(competency.name.isEmpty ? String(localized: "Kompetenz") : competency.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.saveCompetency(competency); dismiss() }.disabled(competency.name.isBlank) }
        }
    }
}

struct AchievementsView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: Achievement?
    @State private var exportFile: ShareFile?

    var body: some View {
        let list = store.achievements.items.sorted { $0.day > $1.day }
        List {
            Section {
                Button { editing = Achievement() } label: { Label("Erfolg dokumentieren", systemImage: "plus") }
                if !list.isEmpty {
                    Button { exportFile = (try? TempFiles.write(MarkdownExport.achievements(list), name: "pothos-erfolge.md")).map { ShareFile(url: $0) } } label: {
                        Label("Für Mitarbeitergespräch / Bewerbung exportieren (Markdown)", systemImage: "square.and.arrow.up")
                    }
                    Button { exportFile = (try? TempFiles.write(CSVExport.achievements.make(store: store), name: CSVExport.achievements.fileName)).map { ShareFile(url: $0) } } label: {
                        Label("Als CSV exportieren", systemImage: "tablecells")
                    }
                }
            }
            ForEach(list) { a in
                Button { editing = a } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(a.title).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary)
                        Text("\(Formatters.date(a.day)) · \(a.category.label)").font(.caption).foregroundStyle(Theme.textSecondary)
                        if !a.impact.isBlank { Text(a.impact).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(2) }
                    }
                }
                .swipeActions { Button(role: .destructive) { store.delete(a, label: a.title) } label: { Label("Löschen", systemImage: "trash") } }
            }
        }
        .pothosBackground()
        .sheet(item: $editing) { a in NavigationStack { AchievementEditor(achievement: a) } }
        .sheet(item: $exportFile) { f in ActivityView(items: [f.url]) }
    }
}

struct AchievementEditor: View {
    @State var achievement: Achievement
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Titel", text: $achievement.title, axis: .vertical)
            Picker("Art", selection: $achievement.category) { ForEach(AchievementCategory.allCases) { Text($0.label).tag($0) } }
            DayField(title: String(localized: "Datum"), day: $achievement.day)
            Section("Beschreibung") { LongTextField(title: String(localized: "Was ist passiert?"), text: $achievement.details) }
            Section("Wirkung") { LongTextField(title: String(localized: "Welche messbare Wirkung hatte es?"), text: $achievement.impact) }
            Section("Nachweis") { LongTextField(title: String(localized: "Belege, Feedback, Kennzahlen"), text: $achievement.evidence) }
            SinglePickerLink(title: String(localized: "Lebensbereich"), items: Picks.areas(store), selection: $achievement.lifeAreaID)
            MultiPickerLink(title: String(localized: "Kompetenzen"), items: Picks.competencies(store), selection: $achievement.competencyIDs)
        }
        .pothosBackground()
        .navigationTitle("Erfolg")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(achievement); dismiss() }.disabled(achievement.title.isBlank) }
        }
    }
}

struct CredentialsView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: Credential?

    var body: some View {
        let list = store.credentials.items.sorted { ($0.state.rawValue, $0.title) < ($1.state.rawValue, $1.title) }
        List {
            Button { editing = Credential() } label: { Label("Zertifizierung / Weiterbildung hinzufügen", systemImage: "plus") }
            ForEach(ProgressState.allCases) { state in
                let group = list.filter { $0.state == state }
                if !group.isEmpty {
                    Section(state.label) {
                        ForEach(group) { c in
                            Button { editing = c } label: {
                                VStack(alignment: .leading) {
                                    Text(c.title).foregroundStyle(Theme.textPrimary)
                                    Text([c.kind.label, c.provider, c.day.map { Formatters.date($0) } ?? ""].filter { !$0.isEmpty }.joined(separator: " · "))
                                        .font(.caption).foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .swipeActions { Button(role: .destructive) { store.delete(c, label: c.title) } label: { Label("Löschen", systemImage: "trash") } }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .sheet(item: $editing) { c in NavigationStack { CredentialEditor(credential: c) } }
    }
}

struct CredentialEditor: View {
    @State var credential: Credential
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Titel", text: $credential.title)
            Picker("Art", selection: $credential.kind) { ForEach(CredentialKind.allCases) { Text($0.label).tag($0) } }
            Picker("Status", selection: $credential.state) { ForEach(ProgressState.allCases) { Text($0.label).tag($0) } }
            TextField("Anbieter", text: $credential.provider)
            OptionalDayField(title: String(localized: "Datum"), day: $credential.day)
            LongTextField(title: String(localized: "Notizen"), text: $credential.notes)
        }
        .pothosBackground()
        .navigationTitle("Weiterbildung")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(credential); dismiss() }.disabled(credential.title.isBlank) }
        }
    }
}
