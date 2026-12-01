import SwiftUI
import Charts
import PothosKit

/// Morning ritual: short (energy, mission, top 3) or full version.
struct MorningCheckInView: View {
    let day: LocalDay
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var checkIn = MorningCheckIn()
    @State private var mission = ""
    @State private var priorities: [DailyPriority] = []
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Version", selection: $checkIn.mode) {
                        ForEach(CheckInMode.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(checkIn.mode == .short ? "Energie, Tagesmission und drei Prioritäten – etwa zwei Minuten." : "Alle zehn Fragen – etwa fünf Minuten.")
                }
                Section("Wie geht es dir?") {
                    RatingRow(title: String(localized: "Energielevel"), value: $checkIn.energy)
                    if checkIn.mode == .full {
                        RatingRow(title: String(localized: "Befinden"), value: $checkIn.mood)
                        LongTextField(title: String(localized: "Wie fühle ich mich heute?"), text: $checkIn.answers.key("feeling"))
                    }
                }
                Section {
                    LongTextField(title: String(localized: "Meine Mission für heute"), text: $mission)
                        .accessibilityIdentifier("missionField")
                    Menu {
                        ForEach(SeedCatalog.missionTemplates, id: \.de) { t in
                            Button(t.text) { mission = t.text }
                        }
                    } label: {
                        Label("Aus Vorlage wählen", systemImage: "text.badge.plus")
                    }
                } header: {
                    Text("Tagesmission")
                }
                PriorityFields(items: $priorities)
                if checkIn.mode == .full {
                    Section("Charaktereigenschaft des Tages") {
                        Picker("Eigenschaft", selection: $checkIn.traitID) {
                            Text("Keine").tag(UUID?.none)
                            ForEach(store.traits.items.filter(\.isActive).sorted { $0.sortIndex < $1.sortIndex }) { t in
                                Text(t.name).tag(UUID?.some(t.id))
                            }
                        }
                    }
                    QuestionFields(questions: QuestionCatalog.morning.filter { $0.key != "feeling" }, answers: $checkIn.answers)
                }
            }
            .pothosBackground()
            .navigationTitle("Morgenritual")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() }.accessibilityIdentifier("cancelMorning") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Abschließen") { save() }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("saveMorning")
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let existing = store.morning(for: day) {
            checkIn = existing
        } else {
            checkIn = MorningCheckIn()
            checkIn.day = day
            checkIn.mode = store.settings.defaultCheckInMode
        }
        let plan = store.dailyPlan(for: day)
        mission = plan?.mission ?? ""
        priorities = plan?.priorities ?? []
        while priorities.count < 3 { priorities.append(DailyPriority()) }
    }

    private func save() {
        checkIn.day = day
        store.saveMorningCheckIn(checkIn, mission: mission.trimmed, priorities: priorities)
        dismiss()
    }
}

/// Evening reflection with optional 1–10 self-ratings.
struct EveningCheckInView: View {
    let day: LocalDay
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var checkIn = EveningCheckIn()
    @State private var priorities: [DailyPriority] = []
    @State private var rate = false
    @State private var loaded = false
    @State private var saved = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Version", selection: $checkIn.mode) {
                        ForEach(CheckInMode.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Bilanz") {
                    TriStatePicker(title: String(localized: "Habe ich meine wichtigsten Tagesziele erreicht?"), value: $checkIn.goalsAchieved)
                    TriStatePicker(title: String(localized: "Habe ich meine Versprechen an mich selbst eingehalten?"), value: $checkIn.promisesKept)
                }
                if !priorities.isEmpty {
                    Section("Prioritäten von heute") {
                        ForEach($priorities) { $p in
                            Toggle(p.text, isOn: $p.isDone)
                        }
                    }
                }
                QuestionFields(questions: checkIn.mode == .short ? QuestionCatalog.evening.filter(\.isShort) : QuestionCatalog.evening,
                               answers: $checkIn.answers)
                Section {
                    Toggle("Tag bewerten (1–10)", isOn: $rate.animation())
                    if rate {
                        ForEach(RatingDimension.allCases) { d in
                            RatingRow(title: d.label, value: ratingBinding(d))
                        }
                    }
                } footer: {
                    Text("Subjektive Selbsteinschätzung – keine wissenschaftliche Persönlichkeitsmessung.")
                }
            }
            .pothosBackground()
            .navigationTitle("Abendreflexion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Abschließen") { save() }.fontWeight(.semibold).accessibilityIdentifier("saveEvening")
                }
            }
            .onAppear(perform: load)
            .alert("Reflexion gespeichert", isPresented: $saved) {
                Button("Gute Nacht") { dismiss() }
            } message: {
                Text(closingMessage)
            }
        }
    }

    private var closingMessage: String {
        if checkIn.goalsAchieved == .no || checkIn.promisesKept == .no {
            return String(localized: "Ein unvollkommener Tag ist eine Information, kein Urteil. Was du heute erkannt hast, macht morgen leichter.")
        }
        return String(localized: "Du hast deinen Tag bewusst abgeschlossen. Ruhe ist Teil der Disziplin.")
    }

    private func ratingBinding(_ d: RatingDimension) -> Binding<Int?> {
        Binding<Int?>(get: { checkIn.ratings[d.rawValue] }, set: { checkIn.ratings[d.rawValue] = $0 })
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let existing = store.evening(for: day) {
            checkIn = existing
            rate = !existing.ratings.isEmpty
        } else {
            checkIn = EveningCheckIn()
            checkIn.day = day
            checkIn.mode = store.settings.defaultCheckInMode
        }
        priorities = (store.dailyPlan(for: day)?.priorities ?? []).filter { !$0.text.isBlank }
    }

    private func save() {
        checkIn.day = day
        if !rate { checkIn.ratings = [:] }
        if !priorities.isEmpty {
            store.updateDailyPlan(for: day) { $0.priorities = priorities }
        }
        store.saveEveningCheckIn(checkIn)
        saved = true
    }
}

struct TriStatePicker: View {
    let title: String
    @Binding var value: TriState?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline)
            Picker(title, selection: $value) {
                Text("–").tag(TriState?.none)
                ForEach(TriState.allCases) { Text($0.label).tag(TriState?.some($0)) }
            }
            .pickerStyle(.segmented)
        }
    }
}

/// History of all check-ins with energy chart.
struct CheckInHistoryView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let days = Array(Set(store.mornings.items.map(\.day) + store.evenings.items.map(\.day))).sorted(by: >)
        let energy = AnalyticsEngine.energySeries(store, range: .last(60, endingOn: store.today))
        List {
            if !energy.isEmpty {
                Section("Energie (60 Tage)") {
                    Chart(energy) { p in
                        LineMark(x: .value("Tag", p.day.noon()), y: .value("Energie", p.value))
                            .foregroundStyle(by: .value("Zeitpunkt", p.series))
                            .interpolationMethod(.catmullRom)
                    }
                    .chartYScale(domain: 0...10)
                    .frame(height: 160)
                }
            }
            if days.isEmpty {
                EmptyHint(title: String(localized: "Noch keine Check-ins"), message: String(localized: "Deine Morgen- und Abendrituale erscheinen hier."), symbol: "sunrise")
            }
            ForEach(days, id: \.self) { day in
                NavigationLink {
                    CheckInDayDetail(day: day)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Formatters.weekdayDate(day)).font(.subheadline.weight(.medium))
                        HStack(spacing: 10) {
                            if let m = store.morning(for: day) {
                                Label(m.energy.map { "\($0)/10" } ?? "–", systemImage: "sunrise")
                            }
                            if store.evening(for: day) != nil {
                                Label("Reflexion", systemImage: "moon.stars")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        if let mission = store.dailyPlan(for: day)?.mission, !mission.isBlank {
                            Text(mission).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(1)
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Check-in-Verlauf")
    }
}

struct CheckInDayDetail: View {
    let day: LocalDay
    @Environment(PothosStore.self) private var store
    @State private var editMorning = false
    @State private var editEvening = false

    var body: some View {
        let morning = store.morning(for: day)
        let evening = store.evening(for: day)
        let plan = store.dailyPlan(for: day)
        List {
            if let plan {
                Section("Tagesplan") {
                    if !plan.mission.isBlank { Text(plan.mission).font(.pothosQuote) }
                    ForEach(plan.priorities) { p in
                        Label(p.text, systemImage: p.isDone ? "checkmark.circle.fill" : "circle")
                    }
                    if !plan.note.isBlank { Text(plan.note).font(.subheadline) }
                }
            }
            Section {
                if let morning {
                    LabeledContent("Energie", value: morning.energy.map { "\($0)/10" } ?? "–")
                    if let mood = morning.mood { LabeledContent("Befinden", value: "\(mood)/10") }
                    if let t = store.traits.item(morning.traitID) { LabeledContent("Eigenschaft", value: t.name) }
                    AnswerList(questions: QuestionCatalog.morning, answers: morning.answers)
                    Text("Erfasst: \(Formatters.dateTime(morning.createdAt))").font(.caption).foregroundStyle(Theme.textSecondary)
                } else {
                    Text("Kein Morgen-Check-in").foregroundStyle(Theme.textSecondary)
                }
                Button(morning == nil ? "Nachtragen" : "Bearbeiten") { editMorning = true }
            } header: { Text("Morgen") }
            Section {
                if let evening {
                    if let g = evening.goalsAchieved { LabeledContent("Tagesziele erreicht", value: g.label) }
                    if let p = evening.promisesKept { LabeledContent("Versprechen gehalten", value: p.label) }
                    ForEach(RatingDimension.allCases) { d in
                        if let r = evening.rating(d) { LabeledContent(d.label, value: "\(r)/10") }
                    }
                    AnswerList(questions: QuestionCatalog.evening, answers: evening.answers)
                    Text("Erfasst: \(Formatters.dateTime(evening.createdAt))").font(.caption).foregroundStyle(Theme.textSecondary)
                } else {
                    Text("Keine Abendreflexion").foregroundStyle(Theme.textSecondary)
                }
                Button(evening == nil ? "Nachtragen" : "Bearbeiten") { editEvening = true }
            } header: { Text("Abend") }
        }
        .pothosBackground()
        .navigationTitle(Formatters.date(day))
        .sheet(isPresented: $editMorning) { MorningCheckInView(day: day) }
        .sheet(isPresented: $editEvening) { EveningCheckInView(day: day) }
    }
}

/// Read-only list of answered questions.
struct AnswerList: View {
    let questions: [Question]
    let answers: [String: String]

    var body: some View {
        ForEach(questions.filter { !(answers[$0.key] ?? "").isBlank }) { q in
            VStack(alignment: .leading, spacing: 4) {
                Text(q.prompt.text).font(.caption.weight(.medium)).foregroundStyle(Theme.textSecondary)
                Text(answers[q.key] ?? "").font(.body).foregroundStyle(Theme.textPrimary)
            }
            .padding(.vertical, 2)
        }
    }
}
