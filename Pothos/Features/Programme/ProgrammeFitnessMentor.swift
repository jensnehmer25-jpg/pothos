import SwiftUI
import Charts
import PothosKit

// MARK: - 90-day programme

struct ProgrammeView: View {
    @Environment(PothosStore.self) private var store
    @State private var confirmRestart = false
    @State private var finalReflection: [String: String] = [:]
    @State private var weekNote = ""

    var body: some View {
        let today = store.today
        List {
            if let p = store.activeProgramme ?? store.latestProgramme {
                let state = ProgrammeEngine.state(p, today: today)
                Section {
                    HStack(spacing: 16) {
                        ProgressRing(value: state.progress, lineWidth: 8, label: "\(state.day)").frame(width: 78, height: 78)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Phase \(state.phase.rawValue): \(state.phase.title)").font(.pothosHeadline)
                            Text("Tag \(state.day) von 90 · Woche \(state.week) · \(p.status.label)").font(.caption).foregroundStyle(Theme.textSecondary)
                            Text("Gestartet am \(Formatters.date(p.startDay))").font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                    HStack {
                        if p.status == .active { Button("Pausieren") { store.pauseProgramme() }.buttonStyle(.bordered) }
                        if p.status == .paused { Button("Fortsetzen") { store.resumeProgramme() }.buttonStyle(.borderedProminent) }
                        Button("Neu starten") { confirmRestart = true }.buttonStyle(.bordered)
                        if state.isFinished && p.status != .completed {
                            Button("Abschließen") { var x = p; x.status = .completed; store.save(x) }.buttonStyle(.borderedProminent)
                        }
                    }
                }
                Section("Fokus der Phase") {
                    ForEach(ProgrammeCatalog.phaseFocus[state.phase] ?? [], id: \.de) { f in
                        Label(f.text, systemImage: "smallcircle.filled.circle").font(.subheadline)
                    }
                }
                ForEach(1...13, id: \.self) { week in
                    let tasks = ProgrammeCatalog.tasks(week: week)
                    Section {
                        ForEach(tasks) { t in
                            Button { store.toggleProgrammeTask(t.key) } label: {
                                HStack {
                                    CheckCircle(isOn: p.completedTaskKeys.contains(t.key), size: 22)
                                    Text(t.title.text).foregroundStyle(Theme.textPrimary).font(.subheadline)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        if week == state.week {
                            TextField("Wochenreflexion", text: Binding(
                                get: { p.weeklyNotes["\(week)"] ?? "" },
                                set: { v in var x = p; x.weeklyNotes["\(week)"] = v; store.save(x) }), axis: .vertical)
                        }
                    } header: {
                        Text("Woche \(week)\(week == state.week ? " · aktuell" : "")")
                    }
                }
                if state.isFinished || p.status == .completed {
                    Section { Text("90-Tage-Reflexion").font(.pothosTitle3) }
                        .onAppear { if finalReflection.isEmpty { finalReflection = p.finalReflection } }
                    QuestionFields(questions: QuestionCatalog.programmeFinal, answers: $finalReflection)
                    Section {
                        Button("Reflexion sichern") {
                            var x = p
                            x.finalReflection = finalReflection
                            x.status = .completed
                            store.save(x)
                            var entry = JournalEntry()
                            entry.kind = .personalMilestone
                            entry.title = String(localized: "90-Tage-Programm abgeschlossen")
                            entry.body = QuestionCatalog.programmeFinal.compactMap { q in finalReflection[q.key].flatMap { $0.isBlank ? nil : "**\(q.prompt.text)**\n\($0)" } }.joined(separator: "\n\n")
                            store.save(entry)
                        }
                    }
                }
            } else {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Eine strukturierte Einführung in die Philosophie von PÓTHOS.").font(.pothosHeadline)
                        Text("Phase 1 – Foundation (Tag 1–30)\nPhase 2 – Expansion (Tag 31–60)\nPhase 3 – Mastery (Tag 61–90)").font(.subheadline).foregroundStyle(Theme.textSecondary)
                    }
                    Button("Programm heute starten") { store.startProgramme() }.buttonStyle(.borderedProminent)
                }
            }
        }
        .pothosBackground()
        .navigationTitle("90-Tage-Programm")
        .confirmationDialog("Programm neu starten?", isPresented: $confirmRestart, titleVisibility: .visible) {
            Button("Neu starten") { store.startProgramme() }
        } message: {
            Text("Das bisherige Programm bleibt in der Historie erhalten.")
        }
    }
}

// MARK: - Fitness

struct FitnessView: View {
    @Environment(PothosStore.self) private var store
    @State private var addingWorkout = false
    @State private var addingBody = false
    @State private var importMessage: String?
    @State private var importing = false

    var body: some View {
        let today = store.today
        let range = DayRange.last(84, endingOn: today)
        let workouts = store.workouts.items.sorted { $0.day > $1.day }
        let weekly = AnalyticsEngine.workoutSeries(store, range: range)
        let bodyLogs = store.bodyLogs.items.filter { range.contains($0.day) }.sorted { $0.day < $1.day }
        let thisWeek = DayRange.week(containing: today, firstWeekday: store.settings.firstWeekday)
        let weekWorkouts = workouts.filter { thisWeek.contains($0.day) }
        List {
            Section {
                HStack {
                    StatTile(title: String(localized: "Diese Woche"), value: "\(weekWorkouts.count)", caption: Formatters.minutes(weekWorkouts.reduce(0) { $0 + $1.minutes }))
                    StatTile(title: String(localized: "Kraft"), value: "\(weekWorkouts.filter { $0.kind == .strength }.count)")
                    StatTile(title: String(localized: "Ausdauer"), value: "\(weekWorkouts.filter { $0.kind.isEndurance }.count)")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section("Trainingshäufigkeit (12 Wochen)") {
                Chart(weekly) { p in
                    BarMark(x: .value("Woche", p.day.noon(), unit: .weekOfYear), y: .value("Trainings", p.value))
                        .foregroundStyle(Pillar.aurelius.color.gradient)
                }
                .frame(height: 140)
            }
            if bodyLogs.contains(where: { $0.weightKg != nil }) {
                Section("Körpergewicht") {
                    Chart(bodyLogs.filter { $0.weightKg != nil }) { b in
                        LineMark(x: .value("Tag", b.day.noon()), y: .value("kg", b.weightKg ?? 0))
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 120)
                }
            }
            if bodyLogs.contains(where: { $0.sleepHours != nil }) {
                Section("Schlaf (Stunden)") {
                    Chart(bodyLogs.filter { $0.sleepHours != nil }) { b in
                        BarMark(x: .value("Tag", b.day.noon(), unit: .day), y: .value("h", b.sleepHours ?? 0))
                            .foregroundStyle(Pillar.aurelius.color.opacity(0.7))
                    }
                    .frame(height: 120)
                }
            }
            Section {
                Button { addingWorkout = true } label: { Label("Training erfassen", systemImage: "plus") }
                Button { addingBody = true } label: { Label("Körperwerte erfassen", systemImage: "scalemass") }
                if store.settings.healthKitEnabled {
                    Button {
                        importing = true
                        Task {
                            do {
                                let r = try await HealthService.importLast(days: 30, into: store)
                                importMessage = String(localized: "\(r.workouts) Trainings und \(r.bodyLogs) Tageswerte übernommen.")
                            } catch {
                                importMessage = error.localizedDescription
                            }
                            importing = false
                        }
                    } label: {
                        Label(importing ? "Importiere …" : "Aus Apple Health übernehmen (30 Tage)", systemImage: "heart.text.square")
                    }
                    .disabled(importing)
                }
            } footer: {
                Text("Regeneration ist Teil von Disziplin. PÓTHOS stellt keine medizinischen Diagnosen.")
            }
            Section("Trainings") {
                if workouts.isEmpty { Text("Noch keine Trainings erfasst.").foregroundStyle(Theme.textSecondary) }
                ForEach(workouts.prefix(60)) { w in
                    HStack {
                        Image(systemName: w.kind.symbol).foregroundStyle(Pillar.aurelius.color).frame(width: 28)
                        VStack(alignment: .leading) {
                            Text(w.kind.label)
                            Text("\(Formatters.date(w.day)) · \(Formatters.minutes(w.minutes))\(w.distanceKm.map { " · \(NumberText.format($0)) km" } ?? "")")
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        if w.source == "health" { Image(systemName: "heart.fill").font(.caption2).foregroundStyle(Theme.textSecondary) }
                    }
                    .swipeActions { Button(role: .destructive) { store.delete(w, label: w.kind.label) } label: { Label("Löschen", systemImage: "trash") } }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Körper")
        .sheet(isPresented: $addingWorkout) { NavigationStack { WorkoutEditor() } }
        .sheet(isPresented: $addingBody) { NavigationStack { BodyLogEditor() } }
        .alert("Apple Health", isPresented: Binding(get: { importMessage != nil }, set: { if !$0 { importMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(importMessage ?? "") }
    }
}

struct WorkoutEditor: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var workout = Workout()
    @State private var minutes: Int? = 45
    @State private var intensity: Int?

    var body: some View {
        Form {
            Picker("Art", selection: $workout.kind) { ForEach(WorkoutKind.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) } }
            DayField(title: String(localized: "Datum"), day: $workout.day)
            IntField(title: String(localized: "Dauer"), value: $minutes, unit: String(localized: "Min."))
            NumberField(title: String(localized: "Distanz"), value: $workout.distanceKm, unit: "km")
            RatingRow(title: String(localized: "Gefühlte Intensität"), value: $intensity)
            TextField("Notiz", text: $workout.note, axis: .vertical)
        }
        .pothosBackground()
        .navigationTitle("Training")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    workout.minutes = max(0, minutes ?? 0)
                    workout.intensity = intensity
                    store.save(workout)
                    autoCompleteHabits()
                    dismiss()
                }
            }
        }
    }

    /// Completes the strength / endurance starter habits for that day.
    private func autoCompleteHabits() {
        let key = workout.kind == .strength ? "strength" : (workout.kind.isEndurance ? "endurance" : nil)
        guard let key, let habit = store.habits.items.first(where: { $0.templateKey == key && !$0.isArchived }) else { return }
        if store.habitLog(habitID: habit.id, day: workout.day) == nil {
            store.setHabitValue(habit, day: workout.day, value: 1)
        }
    }
}

struct BodyLogEditor: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var log = BodyLog()

    var body: some View {
        Form {
            DayField(title: String(localized: "Datum"), day: $log.day)
            NumberField(title: String(localized: "Körpergewicht"), value: $log.weightKg, unit: "kg")
            NumberField(title: String(localized: "Schlafdauer"), value: $log.sleepHours, unit: "h")
            RatingRow(title: String(localized: "Regeneration"), value: $log.recovery)
            RatingRow(title: String(localized: "Energielevel"), value: $log.energy)
            TextField("Notiz", text: $log.note, axis: .vertical)
        }
        .pothosBackground()
        .navigationTitle("Körperwerte")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: log.day) { _, day in
            if let existing = store.bodyLogs.items.first(where: { $0.day == day }) { log = existing }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(log); dismiss() } }
        }
    }
}

// MARK: - Mentor

struct MentorView: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        let insights = store.settings.mentorEnabled ? MentorEngine.insights(store) : []
        List {
            Section {
                Text("Der Mentor wertet ausschließlich deine lokal erfassten Daten nach transparenten Regeln aus. Die vier Perspektiven sind moderne, philosophisch inspirierte Betrachtungsweisen – keine Zitate oder Simulationen historischer Personen.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                Toggle("Mentor aktiv", isOn: Binding(get: { store.settings.mentorEnabled }, set: { v in store.updateSettings { $0.mentorEnabled = v } }))
            }
            if store.settings.mentorEnabled && insights.isEmpty {
                EmptyHint(title: String(localized: "Keine Hinweise"), message: String(localized: "Aktuell gibt es keine Auffälligkeiten in deinen Daten."), symbol: "checkmark.seal")
            }
            ForEach(insights) { insight in
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Perspektive \(insight.perspective.label)", systemImage: insight.perspective.symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(insight.perspective.color)
                        Text(insight.title).font(.pothosHeadline)
                        Text(insight.message).font(.subheadline)
                        Text("Datengrundlage: \(insight.evidence)").font(.caption).foregroundStyle(Theme.textSecondary)
                        if let link = insight.link {
                            Button("Öffnen") { router.open(link) }.font(.caption.weight(.semibold))
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Mentor")
    }
}

// MARK: - Tasks

struct ActionItemsView: View {
    @Environment(PothosStore.self) private var store
    @State private var newTitle = ""
    @State private var showDone = false
    @State private var editing: ActionItem?

    var body: some View {
        let items = store.actionItems.items.filter { showDone || !$0.isDone }
            .sorted { ($0.isDone ? 1 : 0, $0.dueDay ?? LocalDay(year: 9999, month: 1, day: 1)) < ($1.isDone ? 1 : 0, $1.dueDay ?? LocalDay(year: 9999, month: 1, day: 1)) }
        List {
            Section {
                HStack {
                    TextField("Neue Aufgabe", text: $newTitle).onSubmit(add)
                    Button("Hinzufügen", action: add).disabled(newTitle.isBlank)
                }
            }
            Section {
                ForEach(items) { item in
                    HStack {
                        Button {
                            var i = item
                            i.isDone.toggle()
                            i.doneAt = i.isDone ? Date() : nil
                            store.save(i)
                        } label: { CheckCircle(isOn: item.isDone, size: 22) }
                        .buttonStyle(.plain)
                        Button { editing = item } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).foregroundStyle(item.isDone ? Theme.textSecondary : Theme.textPrimary).strikethrough(item.isDone)
                                HStack(spacing: 6) {
                                    if let d = item.dueDay { Text(Formatters.relative(d, today: store.today)) }
                                    if let g = store.goals.item(item.goalID) { Text("· \(g.title)") }
                                }
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .swipeActions { Button(role: .destructive) { store.delete(item, label: item.title) } label: { Label("Löschen", systemImage: "trash") } }
                }
                Toggle("Erledigte anzeigen", isOn: $showDone)
            }
        }
        .pothosBackground()
        .navigationTitle("Aufgaben")
        .sheet(item: $editing) { item in NavigationStack { ActionItemEditor(item: item) } }
    }

    private func add() {
        guard !newTitle.isBlank else { return }
        var i = ActionItem()
        i.title = newTitle.trimmed
        i.dueDay = store.today
        store.save(i)
        newTitle = ""
    }
}

struct ActionItemEditor: View {
    @State var item: ActionItem
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Aufgabe", text: $item.title, axis: .vertical)
            OptionalDayField(title: String(localized: "Fällig am"), day: $item.dueDay)
            SinglePickerLink(title: String(localized: "Dient dem Ziel"), items: Picks.goals(store), selection: $item.goalID)
            LongTextField(title: String(localized: "Notizen"), text: $item.notes)
            Toggle("Erledigt", isOn: $item.isDone)
        }
        .pothosBackground()
        .navigationTitle("Aufgabe")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    if item.isDone && item.doneAt == nil { item.doneAt = Date() }
                    store.save(item)
                    dismiss()
                }
            }
        }
    }
}
