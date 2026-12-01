import SwiftUI
import PothosKit

/// The daily command centre. Adapts to time of day and completed rituals.
struct TodayView: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var showSettings = false
    @State private var quickJournal = false
    @State private var quickInsight = false

    private var hour: Int { Calendar.current.component(.hour, from: Date()) }

    var body: some View {
        let today = store.today
        let morningDone = store.morning(for: today) != nil
        let eveningDone = store.evening(for: today) != nil
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    TodayHeader()
                    OnboardingResumeCard()
                    if !morningDone && hour < 14 {
                        RitualCard(kind: .morning, prominent: true)
                    } else if !eveningDone && hour >= 17 {
                        RitualCard(kind: .evening, prominent: true)
                    }
                    MissionCard()
                    PrioritiesCard()
                    NextActionCard()
                    HabitsTodayCard()
                    ChallengeCard()
                    FocusCard()
                    ReadingCard()
                    MilestonesCard()
                    ProgrammeCard()
                    DueTasksCard()
                    MentorCard()
                    RitualStatusRow(morningDone: morningDone, eveningDone: eveningDone)
                    ManifestoCard()
                    ImpulseCard()
                    DayNoteCard()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("PÓTHOS").font(.pothosHeadline).tracking(4).foregroundStyle(Theme.accent)
                }
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button { router.sheet = .morning } label: { Label("Morgen-Check-in", systemImage: "sunrise") }
                        Button { router.sheet = .evening } label: { Label("Abendreflexion", systemImage: "moon.stars") }
                        Button { quickJournal = true } label: { Label("Journaleintrag", systemImage: "square.and.pencil") }
                        Button { quickInsight = true } label: { Label("Erkenntnis festhalten", systemImage: "lightbulb") }
                    } label: {
                        Image(systemName: "plus.circle")
                    }
                    .accessibilityLabel("Schnell erfassen")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Einstellungen")
                        .accessibilityIdentifier("settingsButton")
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $quickJournal) { NavigationStack { JournalEditorView(entry: nil) } }
            .sheet(isPresented: $quickInsight) { NavigationStack { KnowledgeEditorView(entry: nil) } }
        }
    }
}

// MARK: - Header

struct TodayHeader: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let profile = store.profile
        let hour = Calendar.current.component(.hour, from: Date())
        let greeting: String = hour < 11 ? String(localized: "Guten Morgen") : (hour < 18 ? String(localized: "Guten Tag") : String(localized: "Guten Abend"))
        VStack(alignment: .leading, spacing: 6) {
            Text(Formatters.weekdayDate(store.today)).overline()
            Text(profile.firstName.isEmpty ? greeting : "\(greeting), \(profile.firstName)")
                .font(.pothosDisplay)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if !profile.motto.isBlank {
                Text(profile.motto)
                    .font(.pothosQuote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

// MARK: - Rituals

struct RitualCard: View {
    enum Kind { case morning, evening }
    let kind: Kind
    var prominent = false
    @Environment(AppRouter.self) private var router

    var body: some View {
        Button {
            router.sheet = kind == .morning ? .morning : .evening
        } label: {
            HStack(spacing: 14) {
                Image(systemName: kind == .morning ? "sunrise.fill" : "moon.stars.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 44, height: 44)
                    .background(Theme.accentSoft, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(kind == .morning ? "Morgenritual" : "Abendreflexion")
                        .font(.pothosHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(kind == .morning
                         ? "Energie, Tagesmission und drei Prioritäten – zwei Minuten."
                         : "Was hat dich heute deinem zukünftigen Ich nähergebracht?")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Theme.textSecondary)
            }
            .padding(16)
            .background(prominent ? Theme.accentSoft : Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous).strokeBorder(Theme.accent.opacity(prominent ? 0.6 : 0.2), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(kind == .morning ? "morningRitualCard" : "eveningRitualCard")
    }
}

struct RitualStatusRow: View {
    let morningDone: Bool
    let eveningDone: Bool
    @Environment(AppRouter.self) private var router

    var body: some View {
        HStack(spacing: 10) {
            chip(title: String(localized: "Morgen-Check-in"), done: morningDone, id: "morningChip") { router.sheet = .morning }
            chip(title: String(localized: "Abend-Check-in"), done: eveningDone, id: "eveningChip") { router.sheet = .evening }
        }
    }

    private func chip(title: String, done: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle.dashed")
                    .foregroundStyle(done ? Theme.positive : Theme.textSecondary)
                Text(title).font(.caption.weight(.medium)).foregroundStyle(Theme.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Theme.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.border, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityValue(done ? Text("erledigt") : Text("offen"))
        .accessibilityIdentifier(id)
    }
}

// MARK: - Mission & priorities

struct MissionCard: View {
    @Environment(PothosStore.self) private var store
    @State private var editing = false

    var body: some View {
        let mission = store.dailyPlan(for: store.today)?.mission ?? ""
        Card {
            CardHeader(title: String(localized: "Tagesmission"), symbol: "scope") {
                Button(mission.isBlank ? "Festlegen" : "Ändern") { editing = true }.font(.caption.weight(.semibold))
            }
            if mission.isBlank {
                Text("Welche Haltung oder Handlung soll diesen Tag prägen?")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                Text(mission)
                    .font(.pothosTitle3)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .sheet(isPresented: $editing) { MissionEditor(day: store.today) }
    }
}

struct MissionEditor: View {
    let day: LocalDay
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Meine Mission für heute") {
                    LongTextField(title: String(localized: "Tagesmission"), text: $text, minLines: 3)
                }
                Section("Vorlagen") {
                    ForEach(SeedCatalog.missionTemplates, id: \.de) { template in
                        Button(template.text) { text = template.text }
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }
            .pothosBackground()
            .navigationTitle("Tagesmission")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        store.updateDailyPlan(for: day) { $0.mission = text.trimmed }
                        dismiss()
                    }
                }
            }
            .onAppear { text = store.dailyPlan(for: day)?.mission ?? "" }
        }
    }
}

struct PrioritiesCard: View {
    @Environment(PothosStore.self) private var store
    @State private var editing = false

    var body: some View {
        let today = store.today
        let priorities = (store.dailyPlan(for: today)?.priorities ?? []).filter { !$0.text.isBlank }
        Card {
            CardHeader(title: String(localized: "Die drei wichtigsten Ziele"), symbol: "list.number") {
                Button(priorities.isEmpty ? "Festlegen" : "Bearbeiten") { editing = true }.font(.caption.weight(.semibold))
            }
            if priorities.isEmpty {
                Text("Definiere bis zu drei Prioritäten – im Morgen-Check-in oder direkt hier.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            ForEach(Array(priorities.enumerated()), id: \.element.id) { index, item in
                Button {
                    store.updateDailyPlan(for: today) { plan in
                        if let i = plan.priorities.firstIndex(where: { $0.id == item.id }) { plan.priorities[i].isDone.toggle() }
                    }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        CheckCircle(isOn: item.isDone)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.text)
                                .strikethrough(item.isDone, color: Theme.textSecondary)
                                .foregroundStyle(item.isDone ? Theme.textSecondary : Theme.textPrimary)
                                .multilineTextAlignment(.leading)
                            if let goal = store.goals.item(item.goalID) {
                                Label(goal.title, systemImage: "arrow.up.forward")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        Spacer(minLength: 0)
                        Text("\(index + 1)").font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                    }
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.success, trigger: item.isDone)
            }
        }
        .sheet(isPresented: $editing) { PrioritiesEditor(day: today) }
    }
}

struct PrioritiesEditor: View {
    let day: LocalDay
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var items: [DailyPriority] = []

    var body: some View {
        NavigationStack {
            Form {
                PriorityFields(items: $items)
            }
            .pothosBackground()
            .navigationTitle("Prioritäten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        store.updateDailyPlan(for: day) { $0.priorities = items.filter { !$0.text.isBlank } }
                        dismiss()
                    }
                }
            }
            .onAppear {
                items = store.dailyPlan(for: day)?.priorities ?? []
                while items.count < 3 { items.append(DailyPriority()) }
            }
        }
    }
}

/// Three priority text fields, each optionally linked to a goal.
struct PriorityFields: View {
    @Binding var items: [DailyPriority]
    @Environment(PothosStore.self) private var store

    var body: some View {
        let goals = store.goals.items.filter { $0.status.isOpen }.sorted { $0.sortIndex < $1.sortIndex }
        ForEach(items.indices, id: \.self) { i in
            Section(String(localized: "Priorität \(i + 1)")) {
                TextField("Was ist heute wirklich wichtig?", text: $items[i].text, axis: .vertical)
                    .accessibilityIdentifier("priority\(i)")
                Picker("Dient dem Ziel", selection: $items[i].goalID) {
                    Text("Kein Ziel").tag(UUID?.none)
                    ForEach(goals) { g in Text(g.title).tag(UUID?.some(g.id)) }
                }
                if items[i].text.isBlank, let suggestion = goals.first(where: { $0.hasNextAction && !items.map(\.text).contains($0.nextAction) }) {
                    Button {
                        items[i].text = suggestion.nextAction
                        items[i].goalID = suggestion.id
                    } label: {
                        Label("Vorschlag: \(suggestion.nextAction)", systemImage: "wand.and.stars")
                            .font(.caption)
                    }
                }
            }
        }
    }
}

// MARK: - Next action & focus

struct NextActionCard: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        if let goal = GoalEngine.nextStrategicAction(goals: store.goals.items, weights: store.settings.priorityWeights, today: store.today) {
            let chain = GoalEngine.ancestors(of: goal, in: store.goals.items)
            Card {
                CardHeader(title: String(localized: "Nächste Handlung mit hoher Wirkung"), symbol: "bolt")
                Text(goal.nextAction)
                    .font(.pothosTitle3)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Button { router.sheet = .goal(goal.id) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(goal.title, systemImage: "target").font(.subheadline.weight(.medium))
                        if !chain.isEmpty {
                            Text("dient: " + chain.reversed().map(\.title).joined(separator: " → "))
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                                .lineLimit(2)
                        }
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.accent)
            }
        }
    }
}

struct FocusCard: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        let today = store.today
        let fw = store.settings.firstWeekday
        let week = DayRange.week(containing: today, firstWeekday: fw)
        let previousWeek = DayRange.week(containing: week.start.adding(days: -1), firstWeekday: fw)
        let weeklyPriorities = (store.review(kind: .weekly, periodStart: previousWeek.start) ?? store.review(kind: .weekly, periodStart: week.start))?.priorities ?? []
        let quarterHorizon = store.horizon(key: "quarter")?.id
        let quarterGoal = store.goals.items.filter { $0.status.isOpen && $0.horizonID == quarterHorizon && quarterHorizon != nil }
            .sorted { ($0.priority, -$0.sortIndex) > ($1.priority, -$1.sortIndex) }.first
        if !weeklyPriorities.isEmpty || quarterGoal != nil {
            Card {
                CardHeader(title: String(localized: "Fokus"), symbol: "scope")
                if !weeklyPriorities.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Wochenpriorität").font(.caption).foregroundStyle(Theme.textSecondary)
                        Text(weeklyPriorities[0]).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary)
                        if weeklyPriorities.count > 1 {
                            Text(weeklyPriorities.dropFirst().joined(separator: " · ")).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(2)
                        }
                    }
                }
                if let goal = quarterGoal {
                    Button { router.sheet = .goal(goal.id) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Quartalsziel").font(.caption).foregroundStyle(Theme.textSecondary)
                            Text(goal.title).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary).multilineTextAlignment(.leading)
                            ProgressBar(value: store.progress(of: goal))
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Habits

struct HabitsTodayCard: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var logging: Habit?

    var body: some View {
        let today = store.today
        let fw = store.settings.firstWeekday
        let index = store.habitLogIndex
        let pauses = store.pauses.items
        let habits = store.activeHabits.filter { HabitEngine.isRelevantToday($0, today: today, logs: index[$0.id] ?? [:], pauses: pauses, firstWeekday: fw) }
        let progress = HabitEngine.todayProgress(habits: store.activeHabits, today: today, logIndex: index, pauses: pauses, firstWeekday: fw)
        Card {
            CardHeader(title: String(localized: "Gewohnheiten heute"), symbol: "checklist") {
                if progress.total > 0 {
                    Text("\(progress.done)/\(progress.total)").font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                }
            }
            if habits.isEmpty {
                Text(store.activeHabits.isEmpty ? "Noch keine Gewohnheiten. Lege sie unter „Entwicklung“ an." : "Für heute ist nichts mehr fällig.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                ProgressBar(value: progress.total > 0 ? Double(progress.done) / Double(progress.total) : 0)
                ForEach(habits) { habit in
                    HabitQuickRow(habit: habit, day: today, onLog: { logging = habit })
                }
            }
        }
        .sheet(item: $logging) { habit in HabitLogSheet(habit: habit, day: today) }
    }
}

struct HabitQuickRow: View {
    let habit: Habit
    let day: LocalDay
    var onLog: () -> Void
    @Environment(PothosStore.self) private var store

    var body: some View {
        let logs = store.logs(for: habit.id)
        let log = logs[day]
        let status = HabitEngine.status(habit, on: day, today: store.today, logs: logs, pauses: store.pauses.items, firstWeekday: store.settings.firstWeekday)
        let done = status == .completed
        HStack(spacing: 12) {
            Button {
                if habit.isCheck || done { store.toggleHabit(habit, day: day) } else { onLog() }
            } label: {
                CheckCircle(isOn: done, tint: habit.pillar.color)
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: done)
            .accessibilityLabel(Text(habit.name))
            .accessibilityValue(done ? Text("erledigt") : Text("offen"))
            .accessibilityIdentifier("habitToggle-\(habit.name)")
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .foregroundStyle(done ? Theme.textSecondary : Theme.textPrimary)
                    .strikethrough(done && habit.isCheck, color: Theme.textSecondary)
                HStack(spacing: 6) {
                    if !habit.schedule.kind.isDayBased {
                        let p = HabitEngine.periodProgress(habit, containing: day, logs: logs, pauses: store.pauses.items, firstWeekday: store.settings.firstWeekday)
                        Text("\(p.done)/\(p.quota) \(habit.schedule.kind == .timesPerWeek ? String(localized: "diese Woche") : String(localized: "diesen Monat"))")
                    } else if !habit.isCheck {
                        Text("\(NumberText.format(log?.value ?? 0)) / \(habit.targetSummary)")
                    }
                    if log?.state == .skipped { Text("bewusst ausgelassen") }
                }
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
            PillarBadge(pillar: habit.pillar, compact: true)
        }
        .contentShape(Rectangle())
        .contextMenu {
            Button { onLog() } label: { Label("Wert erfassen …", systemImage: "number") }
            Button { store.skipHabit(habit, day: day) } label: { Label("Bewusst auslassen", systemImage: "forward") }
            if log != nil {
                Button(role: .destructive) { store.removeHabitLog(habitID: habit.id, day: day) } label: { Label("Eintrag entfernen", systemImage: "xmark") }
            }
        }
    }
}

// MARK: - Reading, milestones, programme, tasks

struct ReadingCard: View {
    @Environment(PothosStore.self) private var store
    @State private var sessionBook: Book?

    var body: some View {
        let today = store.today
        let books = store.currentlyReading
        let settings = store.settings
        let minutesToday = store.readingSessions.items.filter { $0.day == today }.reduce(0) { $0 + $1.minutes }
        let yearGoal = ReadingEngine.yearGoal(books: store.books.items, year: today.year, goal: settings.readingGoalPerYear, today: today)
        Card {
            CardHeader(title: String(localized: "Lesen"), symbol: "book") {
                Text("\(yearGoal.finished)/\(yearGoal.goal) \(String(localized: "Bücher \(String(today.year))"))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
            }
            if books.isEmpty {
                Text("Kein Buch in Arbeit. Wähle eines in der Bibliothek.").font(.subheadline).foregroundStyle(Theme.textSecondary)
            }
            ForEach(books.prefix(2)) { book in
                HStack(spacing: 12) {
                    BookCover(book: book, width: 38)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(book.title).font(.subheadline.weight(.medium)).foregroundStyle(Theme.textPrimary).lineLimit(1)
                        ProgressBar(value: ReadingEngine.progress(book), tint: Pillar.aristotle.color)
                        Text(ReadingEngine.positionText(book)).font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                    Button { sessionBook = book } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                    .accessibilityLabel("Lesesession erfassen")
                }
            }
            if settings.dailyReadingMinutes > 0 {
                Text("Heute: \(minutesToday) von \(settings.dailyReadingMinutes) Minuten")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .sheet(item: $sessionBook) { book in ReadingSessionSheet(book: book) }
    }
}

struct MilestonesCard: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        let today = store.today
        let upcoming = GoalEngine.upcomingMilestones(store.milestones.items, goals: store.goals.items, today: today, days: 21)
        if !upcoming.isEmpty {
            Card {
                CardHeader(title: String(localized: "Anstehende Meilensteine"), symbol: "flag.checkered")
                ForEach(upcoming.prefix(4)) { m in
                    HStack {
                        Button { store.toggleMilestone(m) } label: { CheckCircle(isOn: m.isDone, size: 22) }.buttonStyle(.plain)
                        Button { router.sheet = .goal(m.goalID) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(m.title).foregroundStyle(Theme.textPrimary).font(.subheadline)
                                Text(store.goals.item(m.goalID)?.title ?? "").font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        if let d = m.targetDay {
                            Text(Formatters.relative(d, today: today))
                                .font(.caption)
                                .foregroundStyle(d < today ? Theme.caution : Theme.textSecondary)
                        }
                    }
                }
            }
        }
    }
}

struct ProgrammeCard: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        if let programme = store.activeProgramme {
            let state = ProgrammeEngine.state(programme, today: store.today)
            let tasks = ProgrammeCatalog.tasks(week: state.week)
            let done = tasks.filter { programme.completedTaskKeys.contains($0.key) }.count
            Card {
                CardHeader(title: String(localized: "90-Tage-Programm"), symbol: "mountain.2")
                HStack(spacing: 14) {
                    ProgressRing(value: state.progress, label: "\(state.day)")
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Phase \(state.phase.rawValue) – \(state.phase.title)").font(.subheadline.weight(.medium))
                        Text("Tag \(state.day) von 90 · Woche \(state.week)").font(.caption).foregroundStyle(Theme.textSecondary)
                        Text("Wochenaufgaben: \(done)/\(tasks.count)").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                    if programme.status == .paused {
                        Spacer()
                        Text("pausiert").font(.caption).foregroundStyle(Theme.caution)
                    }
                }
            }
        }
    }
}

struct DueTasksCard: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let today = store.today
        let due = store.actionItems.items.filter { !$0.isDone && ($0.dueDay.map { $0 <= today } ?? false) }
            .sorted { ($0.dueDay ?? today) < ($1.dueDay ?? today) }
        if !due.isEmpty {
            Card {
                CardHeader(title: String(localized: "Fällige Aufgaben"), symbol: "checkmark.square")
                ForEach(due.prefix(5)) { item in
                    Button {
                        var i = item
                        i.isDone = true
                        i.doneAt = Date()
                        store.save(i)
                    } label: {
                        HStack {
                            CheckCircle(isOn: item.isDone, size: 22)
                            Text(item.title).foregroundStyle(Theme.textPrimary).font(.subheadline)
                            Spacer()
                            if let d = item.dueDay, d < today {
                                Text(Formatters.relative(d, today: today)).font(.caption).foregroundStyle(Theme.caution)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Challenge, mentor, manifesto, impulse, day note

struct ChallengeCard: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let today = store.today
        if let challenge = ChallengeEngine.suggestion(store, day: today) {
            let anchor = store.settings.challengeFrequency == .weekly ? today.startOfWeek(firstWeekday: store.settings.firstWeekday) : today
            let log = store.challengeLog(challengeID: challenge.id, day: anchor)
            if log?.status != .declined {
                Card {
                    CardHeader(title: store.settings.challengeFrequency == .weekly ? String(localized: "Herausforderung der Woche") : String(localized: "Herausforderung des Tages"),
                               symbol: "mountain.2", tint: challenge.category.pillar.color) {
                        Text(challenge.category.label).font(.caption).foregroundStyle(challenge.category.pillar.color)
                    }
                    Text(challenge.title).font(.pothosTitle3).foregroundStyle(Theme.textPrimary).fixedSize(horizontal: false, vertical: true)
                    HStack {
                        switch log?.status {
                        case .completed?:
                            Label("Gemeistert", systemImage: "checkmark.seal.fill").foregroundStyle(Theme.positive).font(.subheadline.weight(.medium))
                        case .accepted?:
                            Button("Gemeistert") { store.setChallenge(challenge, day: anchor, status: .completed) }.buttonStyle(.borderedProminent)
                            Text("angenommen").font(.caption).foregroundStyle(Theme.textSecondary)
                        default:
                            Button("Annehmen") { store.setChallenge(challenge, day: anchor, status: .accepted) }.buttonStyle(.borderedProminent)
                            Button("Nicht heute") { store.setChallenge(challenge, day: anchor, status: .declined) }.buttonStyle(.bordered)
                        }
                    }
                    .font(.subheadline)
                }
            }
        }
    }
}

struct MentorCard: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        if store.settings.mentorEnabled, let insight = MentorEngine.insights(store).first {
            Card {
                CardHeader(title: String(localized: "Mentor · Perspektive \(insight.perspective.label)"), symbol: insight.perspective.symbol, tint: insight.perspective.color)
                Text(insight.title).font(.pothosHeadline).foregroundStyle(Theme.textPrimary)
                Text(insight.message).font(.subheadline).foregroundStyle(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Text(insight.evidence).font(.caption2).foregroundStyle(Theme.textSecondary)
                    Spacer()
                    if let link = insight.link {
                        Button("Ansehen") { router.open(link) }.font(.caption.weight(.semibold))
                    }
                }
            }
        }
    }
}

struct ManifestoCard: View {
    @Environment(PothosStore.self) private var store
    @State private var expanded = false

    var body: some View {
        if store.settings.showManifestoOnDashboard, let manifesto = store.manifesto, manifesto.showOnDashboard, !manifesto.text.isBlank {
            let paragraphs = manifesto.text.components(separatedBy: "\n").map(\.trimmed).filter { !$0.isEmpty }
            Card {
                CardHeader(title: String(localized: "Mein Manifest"), symbol: "scroll") {
                    Button(expanded ? "Weniger" : "Alles") { withAnimation { expanded.toggle() } }.font(.caption.weight(.semibold))
                }
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array((expanded ? paragraphs : Array(paragraphs.prefix(2))).enumerated()), id: \.offset) { _, line in
                        Text(line).font(.pothosQuote).foregroundStyle(Theme.textPrimary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

struct ImpulseCard: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        if store.settings.showImpulse {
            let impulse = SeedCatalog.impulse(for: store.today)
            Card {
                CardHeader(title: String(localized: "Impuls"), symbol: impulse.pillar.symbol, tint: impulse.pillar.color)
                QuoteBlock(text: impulse.text.text, source: impulse.inspiration.text)
            }
        }
    }
}

struct DayNoteCard: View {
    @Environment(PothosStore.self) private var store
    @State private var editing = false
    @State private var text = ""

    var body: some View {
        let note = store.dailyPlan(for: store.today)?.note ?? ""
        Card {
            CardHeader(title: String(localized: "Tagesnotiz"), symbol: "note.text") {
                Button(note.isBlank ? "Schreiben" : "Bearbeiten") {
                    text = note
                    editing = true
                }
                .font(.caption.weight(.semibold))
            }
            if !note.isBlank {
                Text(note).font(.subheadline).foregroundStyle(Theme.textPrimary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .sheet(isPresented: $editing) {
            NavigationStack {
                Form { LongTextField(title: String(localized: "Notiz"), text: $text, minLines: 6) }
                    .pothosBackground()
                    .navigationTitle("Tagesnotiz")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { editing = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Sichern") {
                                store.updateDailyPlan(for: store.today) { $0.note = text }
                                editing = false
                            }
                        }
                    }
            }
        }
    }
}

/// Offers to continue an interrupted onboarding.
struct OnboardingResumeCard: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        if store.profile.onboardingStep > 0 {
            Card {
                CardHeader(title: String(localized: "Define Your Destiny"), symbol: "sparkles")
                Text("Dein Onboarding ist noch nicht abgeschlossen. Du kannst dort weitermachen, wo du aufgehört hast.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                HStack {
                    Button("Fortsetzen") { store.updateProfile { $0.onboardingCompleted = false } }
                        .buttonStyle(.borderedProminent)
                    Button("Ausblenden") { store.updateProfile { $0.onboardingStep = 0 } }
                        .buttonStyle(.bordered)
                }
            }
        }
    }
}
