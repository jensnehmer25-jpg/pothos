import SwiftUI
import Charts
import PothosKit

/// Hub of the "Entwicklung" tab.
struct DevelopmentView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let today = store.today
        let progress = HabitEngine.todayProgress(habits: store.activeHabits, today: today, logIndex: store.habitLogIndex, pauses: store.pauses.items, firstWeekday: store.settings.firstWeekday)
        let programme = store.activeProgramme
        let openTasks = store.actionItems.items.filter { !$0.isDone }.count
        NavigationStack {
            List {
                Section("Tägliche Disziplin") {
                    NavigationLink { HabitsView() } label: {
                        HubRow(title: String(localized: "Gewohnheiten"), subtitle: String(localized: "Heute \(progress.done)/\(progress.total) erfüllt"), symbol: "checklist", tint: Pillar.aurelius.color)
                    }
                    .accessibilityIdentifier("habitsLink")
                    NavigationLink { ActionItemsView() } label: {
                        HubRow(title: String(localized: "Aufgaben"), subtitle: String(localized: "\(openTasks) offen"), symbol: "checkmark.square", tint: Pillar.aurelius.color)
                    }
                }
                Section("Charakter") {
                    NavigationLink { CharacterView() } label: {
                        HubRow(title: String(localized: "Charakterentwicklung"), subtitle: String(localized: "20 Dimensionen · Radar · Selbsteinschätzung"), symbol: "person.crop.circle.badge.checkmark", tint: Pillar.aristotle.color)
                    }
                    NavigationLink { ChallengesView() } label: {
                        HubRow(title: String(localized: "Herausforderungen"), subtitle: String(localized: "Mut, Disziplin, Strategie, Intellekt …"), symbol: "mountain.2", tint: Pillar.alexander.color)
                    }
                    NavigationLink { ProgrammeView() } label: {
                        HubRow(title: String(localized: "90-Tage-Programm"),
                               subtitle: programme.map { p in String(localized: "Tag \(ProgrammeEngine.state(p, today: today).day) von 90") } ?? String(localized: "Foundation · Expansion · Mastery"),
                               symbol: "calendar.badge.clock", tint: Pillar.alexander.color)
                    }
                }
                Section("Körper & Geist") {
                    NavigationLink { FitnessView() } label: {
                        HubRow(title: String(localized: "Körperliche Entwicklung"), subtitle: String(localized: "Training, Schlaf, Regeneration"), symbol: "figure.strengthtraining.traditional", tint: Pillar.aurelius.color)
                    }
                    NavigationLink { MentorView() } label: {
                        HubRow(title: String(localized: "Persönlicher Mentor"), subtitle: String(localized: "Regelbasierte Hinweise aus deinen Daten"), symbol: "person.2.wave.2", tint: Pillar.machiavelli.color)
                    }
                }
            }
            .pothosBackground()
            .navigationTitle("Entwicklung")
        }
    }
}

// MARK: - Character

struct CharacterView: View {
    @Environment(PothosStore.self) private var store
    @State private var showBaseline = true
    @State private var showTarget = true
    @State private var assessing = false

    var body: some View {
        let traits = store.traits.items.filter(\.isActive).sorted { $0.sortIndex < $1.sortIndex }
        let baseline: [Double?] = traits.map { t in store.assessments(for: t.id).first.map { Double($0.score) } }
        let current: [Double?] = traits.map { t in store.assessments(for: t.id).last.map { Double($0.score) } }
        let target: [Double?] = traits.map { t in t.targetScore.map(Double.init) }
        var series: [RadarSeries] = [RadarSeries(id: "current", label: String(localized: "Aktuell"), values: current, color: Theme.accent)]
        if showBaseline { series.append(RadarSeries(id: "baseline", label: String(localized: "Ausgangszustand"), values: baseline, color: Pillar.aurelius.color, dashed: true)) }
        if showTarget { series.append(RadarSeries(id: "target", label: String(localized: "Zielzustand"), values: target, color: Pillar.aristotle.color, dashed: true)) }
        return List {
            Section {
                if current.allSatisfy({ $0 == nil }) {
                    EmptyHint(title: String(localized: "Noch keine Selbsteinschätzung"), message: String(localized: "Schätze deine Eigenschaften ehrlich ein. Es geht um Richtung, nicht um Perfektion."), symbol: "person.crop.circle.badge.questionmark")
                    Button("Erste Selbsteinschätzung") { assessing = true }.buttonStyle(.borderedProminent)
                } else {
                    RadarChart(axes: traits.map(\.name), series: series)
                        .frame(minHeight: 340)
                    Toggle("Ausgangszustand", isOn: $showBaseline)
                    Toggle("Zielzustand", isOn: $showTarget)
                    Button("Alle Eigenschaften neu einschätzen") { assessing = true }
                }
            } footer: {
                Text("Subjektive Selbsteinschätzung (1–10). Sie ist getrennt von dokumentierten Aktivitäten und kein Nachweis eines „starken Charakters“.")
            }
            ForEach(Pillar.allCases) { pillar in
                let group = traits.filter { $0.pillar == pillar }
                if !group.isEmpty {
                    Section(pillar.label) {
                        ForEach(group) { t in
                            NavigationLink { TraitDetailView(traitID: t.id) } label: {
                                HStack {
                                    Text(t.name)
                                    Spacer()
                                    if let s = store.assessments(for: t.id).last?.score {
                                        Text("\(s)").monospacedDigit().foregroundStyle(Theme.textPrimary)
                                    }
                                    if let target = t.targetScore {
                                        Text("→ \(target)").monospacedDigit().foregroundStyle(Theme.textSecondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Charakter")
        .sheet(isPresented: $assessing) { BulkAssessmentView() }
    }
}

struct BulkAssessmentView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var scores: [UUID: Int?] = [:]

    var body: some View {
        let traits = store.traits.items.filter(\.isActive).sorted { $0.sortIndex < $1.sortIndex }
        NavigationStack {
            Form {
                Section {
                    Text("Wie ausgeprägt ist jede Eigenschaft heute – gemessen an deiner eigenen Definition?").font(.footnote).foregroundStyle(Theme.textSecondary)
                }
                ForEach(traits) { t in
                    RatingRow(title: t.name, value: Binding(get: { scores[t.id] ?? nil }, set: { scores[t.id] = $0 }), tint: t.pillar.color)
                }
            }
            .pothosBackground()
            .navigationTitle("Selbsteinschätzung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        for (id, score) in scores { if let score { store.saveAssessment(traitID: id, score: score) } }
                        dismiss()
                    }
                }
            }
            .onAppear {
                for t in traits { scores[t.id] = store.assessments(for: t.id).last?.score }
            }
        }
    }
}

struct TraitDetailView: View {
    let traitID: UUID
    @Environment(PothosStore.self) private var store
    @State private var editing = false
    @State private var score: Int?
    @State private var note = ""

    var body: some View {
        if let trait = store.traits.item(traitID) {
            detail(trait)
        }
    }

    @ViewBuilder
    private func detail(_ trait: CharacterTrait) -> some View {
        let assessments = store.assessments(for: trait.id)
        let today = store.today
        let range = DayRange.last(30, endingOn: today)
        let linkedHabits = store.habits.items.filter { trait.habitIDs.contains($0.id) || $0.traitIDs.contains(trait.id) }
        let completions = linkedHabits.reduce(0) { sum, h in
            sum + store.logs(for: h.id).values.filter { range.contains($0.day) && HabitEngine.isCompleted(h, log: $0) }.count
        }
        let challengeKeys = Set(store.challenges.items.filter { $0.traitKeys.contains(trait.key ?? "-") }.map(\.id))
        let challengesDone = store.challengeLogs.items.filter { challengeKeys.contains($0.challengeID) && $0.status == .completed && range.contains($0.day) }.count
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    PillarBadge(pillar: trait.pillar)
                    Text(trait.definition.isBlank ? String(localized: "Noch keine persönliche Definition.") : trait.definition).font(.pothosQuote)
                }
            }
            Section {
                if assessments.count >= 2 {
                    Chart(assessments) { a in
                        LineMark(x: .value("Tag", a.day.noon()), y: .value("Wert", a.score))
                        PointMark(x: .value("Tag", a.day.noon()), y: .value("Wert", a.score))
                    }
                    .chartYScale(domain: 0...10)
                    .frame(height: 140)
                    .foregroundStyle(trait.pillar.color)
                }
                HStack {
                    StatTile(title: String(localized: "Ausgang"), value: assessments.first.map { "\($0.score)" } ?? "–")
                    StatTile(title: String(localized: "Aktuell"), value: assessments.last.map { "\($0.score)" } ?? "–")
                    StatTile(title: String(localized: "Ziel"), value: trait.targetScore.map { "\($0)" } ?? "–")
                }
                .listRowBackground(Color.clear)
                RatingRow(title: String(localized: "Heutige Einschätzung"), value: $score, tint: trait.pillar.color)
                TextField("Begründung / beobachtetes Verhalten", text: $note, axis: .vertical)
                Button("Einschätzung sichern") {
                    if let score { store.saveAssessment(traitID: trait.id, score: score, note: note) }
                    note = ""
                }
                .disabled(score == nil)
            } header: {
                Text("Subjektive Selbsteinschätzung")
            }
            Section {
                LabeledContent("Erfüllte verknüpfte Gewohnheiten", value: "\(completions)")
                LabeledContent("Gemeisterte Herausforderungen", value: "\(challengesDone)")
                ForEach(linkedHabits) { h in Label(h.name, systemImage: "checklist").font(.subheadline) }
                ForEach(store.goals.items.filter { trait.goalIDs.contains($0.id) || $0.traitIDs.contains(trait.id) }) { g in
                    Label(g.title, systemImage: "target").font(.subheadline)
                }
            } header: {
                Text("Dokumentierte Aktivitäten (30 Tage)")
            } footer: {
                Text("Objektiv erfasste Aktivitäten – getrennt von deiner Selbsteinschätzung. Aktivität ist kein automatischer Nachweis von Charakter.")
            }
            Section("Persönliche Ausarbeitung") {
                TraitTextRow(title: String(localized: "Warum ist sie mir wichtig?"), text: trait.whyImportant)
                TraitTextRow(title: String(localized: "Gewünschte Entwicklung"), text: trait.desiredDevelopment)
                TraitTextRow(title: String(localized: "Praktische Übungen"), text: trait.practices)
                TraitTextRow(title: String(localized: "Beobachtbare Verhaltensindikatoren"), text: trait.indicators)
                TraitTextRow(title: String(localized: "Persönliche Erfahrungen"), text: trait.experiences)
            }
            if !assessments.isEmpty {
                Section("Historie") {
                    ForEach(assessments.reversed()) { a in
                        HStack(alignment: .top) {
                            Text(Formatters.date(a.day)).font(.caption).foregroundStyle(Theme.textSecondary)
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("\(a.score)/10").monospacedDigit()
                                if !a.note.isBlank { Text(a.note).font(.caption).foregroundStyle(Theme.textSecondary) }
                            }
                        }
                        .swipeActions { Button(role: .destructive) { store.delete(a, label: trait.name) } label: { Label("Löschen", systemImage: "trash") } }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle(trait.name)
        .toolbar { Button("Bearbeiten") { editing = true } }
        .sheet(isPresented: $editing) { NavigationStack { TraitEditor(trait: trait) } }
        .onAppear { score = assessments.first { $0.day == today }?.score }
    }
}

struct TraitTextRow: View {
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.medium)).foregroundStyle(Theme.textSecondary)
            Text(text.isBlank ? "–" : text).font(.subheadline)
        }
    }
}

struct TraitEditor: View {
    @State var trait: CharacterTrait
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section("Eigenschaft") {
                TextField("Name", text: $trait.name)
                Picker("Säule", selection: $trait.pillar) { ForEach(Pillar.allCases) { Text($0.label).tag($0) } }
                Toggle("Aktiv", isOn: $trait.isActive)
            }
            Section("Persönliche Definition") { LongTextField(title: String(localized: "Definition"), text: $trait.definition) }
            Section("Warum ist diese Eigenschaft für mich wichtig?") { LongTextField(title: String(localized: "Begründung"), text: $trait.whyImportant) }
            Section("Gewünschte Entwicklung") {
                LongTextField(title: String(localized: "Entwicklung"), text: $trait.desiredDevelopment)
                RatingRow(title: String(localized: "Persönlicher Zielwert"), value: $trait.targetScore, tint: trait.pillar.color)
            }
            Section("Praktische Übungen") { LongTextField(title: String(localized: "Übungen"), text: $trait.practices) }
            Section("Beobachtbare Verhaltensindikatoren") { LongTextField(title: String(localized: "Indikatoren"), text: $trait.indicators) }
            Section("Persönliche Erfahrungen") { LongTextField(title: String(localized: "Erfahrungen"), text: $trait.experiences) }
            Section("Verknüpfungen") {
                MultiPickerLink(title: String(localized: "Gewohnheiten"), items: Picks.habits(store), selection: $trait.habitIDs)
                MultiPickerLink(title: String(localized: "Ziele"), items: Picks.goals(store), selection: $trait.goalIDs)
            }
        }
        .pothosBackground()
        .navigationTitle(trait.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(trait); dismiss() } }
        }
    }
}

// MARK: - Challenges

struct ChallengesView: View {
    @Environment(PothosStore.self) private var store
    @State private var adding = false
    @State private var reflecting: ChallengeLog?

    var body: some View {
        let today = store.today
        let suggestion = ChallengeEngine.suggestion(store, day: today)
        let challenges = store.challenges.items.filter { !$0.isArchived }
        let history = store.challengeLogs.items.sorted { $0.day > $1.day }
        List {
            Section {
                Picker("Vorschläge", selection: Binding(get: { store.settings.challengeFrequency }, set: { v in store.updateSettings { $0.challengeFrequency = v } })) {
                    ForEach(ChallengeFrequency.allCases) { Text($0.label).tag($0) }
                }
                if let suggestion {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Vorschlag").overline()
                        Text(suggestion.title).font(.pothosHeadline)
                        Text(suggestion.category.label).font(.caption).foregroundStyle(suggestion.category.pillar.color)
                    }
                }
            } footer: {
                Text("Vorschläge sind frei ablehnbar. Bevorzugt werden Kategorien mit der größten Lücke zwischen Selbsteinschätzung und Zielwert.")
            }
            ForEach(ChallengeCategory.allCases) { cat in
                let list = challenges.filter { $0.category == cat }
                if !list.isEmpty {
                    Section(cat.label) {
                        ForEach(list) { c in
                            let log = store.challengeLog(challengeID: c.id, day: today)
                            HStack {
                                Text(c.title).font(.subheadline)
                                Spacer()
                                if log?.status == .completed {
                                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.positive)
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button { store.setChallenge(c, day: today, status: .completed) } label: { Label("Gemeistert", systemImage: "checkmark") }.tint(Theme.positive)
                                Button { store.setChallenge(c, day: today, status: .accepted) } label: { Label("Annehmen", systemImage: "hand.raised") }.tint(Theme.accent)
                            }
                            .swipeActions(edge: .trailing) {
                                if c.isCustom {
                                    Button(role: .destructive) { store.delete(c, label: c.title) } label: { Label("Löschen", systemImage: "trash") }
                                } else {
                                    Button { var x = c; x.isArchived = true; store.save(x) } label: { Label("Ausblenden", systemImage: "eye.slash") }
                                }
                            }
                        }
                    }
                }
            }
            if !history.isEmpty {
                Section("Verlauf") {
                    ForEach(history.prefix(40)) { log in
                        Button { reflecting = log } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.challenges.item(log.challengeID)?.title ?? "–").font(.subheadline).foregroundStyle(Theme.textPrimary)
                                Text("\(Formatters.date(log.day)) · \(log.status.label)").font(.caption).foregroundStyle(Theme.textSecondary)
                                if !log.reflection.isBlank { Text(log.reflection).font(.caption).foregroundStyle(Theme.textSecondary) }
                            }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Herausforderungen")
        .toolbar { Button { adding = true } label: { Image(systemName: "plus") }.accessibilityLabel("Eigene Herausforderung") }
        .sheet(isPresented: $adding) { NavigationStack { ChallengeEditor() } }
        .sheet(item: $reflecting) { log in NavigationStack { ChallengeReflection(log: log) } }
    }
}

struct ChallengeEditor: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var challenge: Challenge = { var c = Challenge(); c.isCustom = true; return c }()

    var body: some View {
        Form {
            TextField("Herausforderung", text: $challenge.title, axis: .vertical)
            Picker("Kategorie", selection: $challenge.category) { ForEach(ChallengeCategory.allCases) { Text($0.label).tag($0) } }
            LongTextField(title: String(localized: "Details (optional)"), text: $challenge.details)
        }
        .pothosBackground()
        .navigationTitle("Eigene Herausforderung")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(challenge); dismiss() }.disabled(challenge.title.isBlank) }
        }
    }
}

struct ChallengeReflection: View {
    @State var log: ChallengeLog
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Picker("Status", selection: $log.status) { ForEach(ChallengeStatus.allCases) { Text($0.label).tag($0) } }
            Section("Reflexion: Was habe ich erlebt und gelernt?") {
                LongTextField(title: String(localized: "Reflexion"), text: $log.reflection, minLines: 4)
            }
        }
        .pothosBackground()
        .navigationTitle(store.challenges.item(log.challengeID)?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { log.updatedAt = Date(); store.save(log); dismiss() } }
        }
    }
}
