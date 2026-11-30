import SwiftUI
import Charts
import PothosKit

struct HabitsView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: Habit?
    @State private var creating = false
    @State private var showArchived = false

    var body: some View {
        let today = store.today
        let habits = store.activeHabits
        let archived = store.habits.items.filter(\.isArchived)
        List {
            Section {
                ForEach(habits) { habit in
                    NavigationLink {
                        HabitDetailView(habitID: habit.id)
                    } label: {
                        HabitListRow(habit: habit, today: today)
                    }
                    .swipeActions(edge: .trailing) {
                        Button { store.toggleHabit(habit, day: today) } label: { Label("Heute", systemImage: "checkmark") }
                            .tint(Theme.positive)
                        Button { var h = habit; h.isArchived = true; store.saveHabit(h) } label: { Label("Archivieren", systemImage: "archivebox") }
                    }
                }
                .onMove { from, to in
                    var list = habits
                    list.move(fromOffsets: from, toOffset: to)
                    store.reorderHabits(list)
                }
                if habits.isEmpty {
                    EmptyHint(title: String(localized: "Keine aktiven Gewohnheiten"), message: String(localized: "Lege eine eigene Gewohnheit an oder übernimm die Startgewohnheiten in den Einstellungen."), symbol: "checklist")
                }
            } footer: {
                Text("Serien sind ein Hinweis auf Beständigkeit, kein Selbstzweck. Pausen, Urlaub und Regeneration zählen nie negativ.")
            }
            Section {
                NavigationLink { PausesView() } label: { HubRow(title: String(localized: "Pausen & Regeneration"), subtitle: String(localized: "Urlaub, Krankheit, geplante Ruhetage"), symbol: "leaf") }
                if !archived.isEmpty {
                    DisclosureGroup(String(localized: "Archiv (\(archived.count))"), isExpanded: $showArchived) {
                        ForEach(archived) { h in
                            HStack {
                                Text(h.name).foregroundStyle(Theme.textSecondary)
                                Spacer()
                                Button("Reaktivieren") { var x = h; x.isArchived = false; store.saveHabit(x) }.font(.caption)
                            }
                            .swipeActions { Button(role: .destructive) { store.deleteHabit(h) } label: { Label("Löschen", systemImage: "trash") } }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Gewohnheiten")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
            ToolbarItem(placement: .topBarTrailing) {
                Button { creating = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Gewohnheit hinzufügen")
                    .accessibilityIdentifier("addHabit")
            }
        }
        .sheet(isPresented: $creating) { NavigationStack { HabitEditorView(habit: nil) } }
    }
}

struct HabitListRow: View {
    let habit: Habit
    let today: LocalDay
    @Environment(PothosStore.self) private var store

    var body: some View {
        let logs = store.logs(for: habit.id)
        let streaks = HabitEngine.streaks(habit, today: today, logs: logs, pauses: store.pauses.items, firstWeekday: store.settings.firstWeekday)
        let status = HabitEngine.status(habit, on: today, today: today, logs: logs, pauses: store.pauses.items, firstWeekday: store.settings.firstWeekday)
        HStack(spacing: 12) {
            Image(systemName: habit.pillar.symbol)
                .foregroundStyle(habit.pillar.color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name).foregroundStyle(Theme.textPrimary)
                Text(habit.targetSummary).font(.caption).foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if status == .completed {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.positive)
                } else if status == .paused {
                    Image(systemName: "leaf").foregroundStyle(Theme.textSecondary)
                }
                if streaks.current > 0 {
                    Text("\(streaks.current) \(unitLabel)").font(.caption2.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private var unitLabel: String {
        switch habit.schedule.kind {
        case .timesPerWeek: return String(localized: "Wo.")
        case .timesPerMonth: return String(localized: "Mon.")
        default: return String(localized: "Tage")
        }
    }
}

// MARK: - Editor

struct HabitEditorView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Habit
    @State private var reminderOn = false
    @State private var confirmDelete = false
    private var isNew: Bool { store.habits.item(draft.id) == nil }

    init(habit: Habit?) {
        _draft = State(initialValue: habit ?? Habit())
        _reminderOn = State(initialValue: habit?.reminder?.enabled ?? false)
    }

    var body: some View {
        Form {
            Section("Gewohnheit") {
                TextField("Name", text: $draft.name)
                    .accessibilityIdentifier("habitName")
                LongTextField(title: String(localized: "Beschreibung (optional)"), text: $draft.details)
                Picker("Philosophische Säule", selection: $draft.pillar) {
                    ForEach(Pillar.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) }
                }
                SinglePickerLink(title: String(localized: "Lebensbereich"), items: Picks.areas(store), selection: $draft.lifeAreaID)
            }
            Section("Erfassung") {
                Picker("Art", selection: $draft.tracking) {
                    ForEach(HabitTracking.allCases) { Text($0.label).tag($0) }
                }
                if draft.tracking != .check {
                    Picker("Richtung", selection: $draft.direction) {
                        ForEach(HabitDirection.allCases) { Text($0.label).tag($0) }
                    }
                    NumberField(title: draft.direction == .reduce ? String(localized: "Höchstens") : String(localized: "Zielwert pro Tag"),
                                value: Binding<Double?>(get: { draft.target }, set: { draft.target = max(0, $0 ?? 0) }))
                    TextField(String(localized: "Einheit (z. B. \(draft.tracking.defaultUnit.text.isEmpty ? "Seiten" : draft.tracking.defaultUnit.text))"), text: $draft.unit)
                }
            }
            Section {
                Picker("Rhythmus", selection: $draft.schedule.kind) {
                    ForEach(ScheduleKind.allCases) { Text($0.label).tag($0) }
                }
                if draft.schedule.kind == .specificDays {
                    WeekdaySelector(selection: $draft.schedule.weekdays)
                }
                if draft.schedule.kind == .timesPerWeek || draft.schedule.kind == .timesPerMonth {
                    Stepper(value: $draft.schedule.times, in: 1...(draft.schedule.kind == .timesPerWeek ? 7 : 31)) {
                        Text("\(draft.schedule.times)× \(draft.schedule.kind == .timesPerWeek ? String(localized: "pro Woche") : String(localized: "pro Monat"))")
                    }
                }
                DayField(title: String(localized: "Beginnt am"), day: $draft.startDay)
            } header: {
                Text("Frequenz")
            } footer: {
                if !isNew { Text("Änderungen an Ziel oder Rhythmus gelten ab heute. Vergangene Tage werden weiter mit der damals gültigen Vorgabe bewertet.") }
            }
            Section("Erinnerung") {
                Toggle("Tägliche Erinnerung", isOn: $reminderOn)
                if reminderOn {
                    TimeField(title: String(localized: "Uhrzeit"),
                              hour: Binding(get: { draft.reminder?.hour ?? 8 }, set: { setReminder(hour: $0, minute: draft.reminder?.minute ?? 0) }),
                              minute: Binding(get: { draft.reminder?.minute ?? 0 }, set: { setReminder(hour: draft.reminder?.hour ?? 8, minute: $0) }))
                }
            }
            Section("Verknüpfungen") {
                MultiPickerLink(title: String(localized: "Ziele"), items: Picks.goals(store), selection: $draft.goalIDs)
                MultiPickerLink(title: String(localized: "Charaktereigenschaften"), items: Picks.traits(store), selection: $draft.traitIDs)
            }
            if !isNew {
                Section {
                    Button(draft.isArchived ? "Reaktivieren" : "Archivieren") { draft.isArchived.toggle() }
                    Button("Löschen", role: .destructive) { confirmDelete = true }
                }
            }
        }
        .pothosBackground()
        .navigationTitle(isNew ? "Neue Gewohnheit" : "Gewohnheit bearbeiten")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") { save() }
                    .disabled(draft.name.isBlank)
                    .accessibilityIdentifier("saveHabit")
            }
        }
        .confirmationDialog("Gewohnheit und alle Einträge löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                store.deleteHabit(draft)
                dismiss()
            }
        } message: {
            Text("Du kannst das Löschen kurz danach rückgängig machen. Alternativ: archivieren.")
        }
    }

    private func setReminder(hour: Int, minute: Int) {
        draft.reminder = NotificationSetting(enabled: true, hour: hour, minute: minute)
    }

    private func save() {
        if draft.tracking == .check { draft.target = 1; draft.direction = .build }
        if draft.schedule.kind == .specificDays && draft.schedule.weekdays.isEmpty { draft.schedule.weekdays = [1, 2, 3, 4, 5] }
        if reminderOn {
            if draft.reminder == nil { draft.reminder = NotificationSetting(enabled: true, hour: 8, minute: 0) }
            draft.reminder?.enabled = true
        } else {
            draft.reminder = nil
        }
        draft.name = draft.name.trimmed
        store.saveHabit(draft)
        dismiss()
    }
}

struct WeekdaySelector: View {
    @Binding var selection: [Int]
    private let names = Calendar.current.veryShortStandaloneWeekdaySymbols // Sunday first

    var body: some View {
        HStack {
            ForEach(1...7, id: \.self) { iso in
                let on = selection.contains(iso)
                Button {
                    if on { selection.removeAll { $0 == iso } } else { selection.append(iso); selection.sort() }
                } label: {
                    Text(names[iso % 7])
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 34, height: 34)
                        .background(on ? Theme.accent : Color.clear, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.border))
                        .foregroundStyle(on ? Color.black : Theme.textPrimary)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

// MARK: - Logging

/// Records a value / skip for a habit on a day (also used for past days).
struct HabitLogSheet: View {
    let habit: Habit
    let day: LocalDay
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var value: Double? = nil
    @State private var note = ""
    @State private var selectedDay: LocalDay

    init(habit: Habit, day: LocalDay) {
        self.habit = habit
        self.day = day
        _selectedDay = State(initialValue: day)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Tag", selection: $selectedDay.asDate, in: ...Date(), displayedComponents: .date)
                }
                if habit.isCheck {
                    Section {
                        Button {
                            store.setHabitValue(habit, day: selectedDay, value: 1, note: note)
                            dismiss()
                        } label: { Label("Als erledigt markieren", systemImage: "checkmark.circle") }
                    }
                } else {
                    Section {
                        NumberField(title: habit.direction == .reduce ? String(localized: "Tatsächlich") : String(localized: "Wert"), value: $value, unit: habit.unitLabel)
                        HStack {
                            ForEach(quickValues, id: \.self) { v in
                                Button("+\(NumberText.format(v))") { value = (value ?? 0) + v }
                                    .buttonStyle(.bordered)
                            }
                        }
                    } footer: {
                        Text("Vorgabe: \(habit.targetSummary)")
                    }
                }
                Section("Notiz") {
                    TextField("Optional", text: $note, axis: .vertical)
                }
                Section {
                    Button { store.skipHabit(habit, day: selectedDay, note: note); dismiss() } label: {
                        Label("Bewusst auslassen (neutral)", systemImage: "forward")
                    }
                    if store.habitLog(habitID: habit.id, day: selectedDay) != nil {
                        Button(role: .destructive) { store.removeHabitLog(habitID: habit.id, day: selectedDay); dismiss() } label: {
                            Label("Eintrag entfernen", systemImage: "xmark")
                        }
                    }
                } footer: {
                    Text("Bewusst ausgelassene Tage zählen weder als Erfolg noch als Misserfolg.")
                }
            }
            .pothosBackground()
            .navigationTitle(habit.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                if !habit.isCheck {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Sichern") {
                            store.setHabitValue(habit, day: selectedDay, value: value ?? 0, note: note)
                            dismiss()
                        }
                        .disabled(value == nil)
                    }
                }
            }
            .onAppear { loadLog() }
            .onChange(of: selectedDay) { _, _ in loadLog() }
        }
        .presentationDetents([.medium, .large])
    }

    private var quickValues: [Double] {
        switch habit.tracking {
        case .duration: return [5, 15, 30]
        case .percent: return [10, 25]
        default: return [1, 5, 10]
        }
    }

    private func loadLog() {
        let log = store.habitLog(habitID: habit.id, day: selectedDay)
        value = log.map { $0.state == .recorded ? $0.value : 0 }
        note = log?.note ?? ""
    }
}

// MARK: - Detail & analytics

struct HabitDetailView: View {
    let habitID: UUID
    @Environment(PothosStore.self) private var store
    @State private var editing = false
    @State private var logDay: LocalDay?

    var body: some View {
        if let habit = store.habits.item(habitID) {
            content(habit)
        } else {
            EmptyHint(title: String(localized: "Gewohnheit nicht gefunden"), message: "", symbol: "questionmark")
        }
    }

    @ViewBuilder
    private func content(_ habit: Habit) -> some View {
        let today = store.today
        let fw = store.settings.firstWeekday
        let logs = store.logs(for: habit.id)
        let pauses = store.pauses.items
        let s30 = HabitEngine.stats(habit, range: .last(30, endingOn: today), today: today, logs: logs, pauses: pauses, firstWeekday: fw)
        let s90 = HabitEngine.stats(habit, range: .last(90, endingOn: today), today: today, logs: logs, pauses: pauses, firstWeekday: fw)
        let s365 = HabitEngine.stats(habit, range: .last(365, endingOn: today), today: today, logs: logs, pauses: pauses, firstWeekday: fw)
        let heatRange = DayRange.last(26 * 7, endingOn: today)
        let statuses = HabitEngine.heatmap(habit, range: heatRange, today: today, logs: logs, pauses: pauses, firstWeekday: fw)
        List {
            Section {
                HStack(spacing: 10) {
                    StatTile(title: String(localized: "Aktuelle Serie"), value: "\(s365.currentStreak)", caption: unitName(s365.unit))
                    StatTile(title: String(localized: "Längste Serie"), value: "\(s365.longestStreak)", caption: unitName(s365.unit))
                }
                HStack(spacing: 10) {
                    StatTile(title: "30 T.", value: rate(s30.rate), caption: "\(s30.completed)/\(s30.due)")
                    StatTile(title: "90 T.", value: rate(s90.rate), caption: "\(s90.completed)/\(s90.due)")
                    StatTile(title: "365 T.", value: rate(s365.rate), caption: "\(s365.completed)/\(s365.due)")
                }
                if let avg = s30.averageValue, !habit.isCheck {
                    LabeledContent("Ø Wert (30 Tage)", value: "\(NumberText.format(avg, maxFraction: 1)) \(habit.unitLabel)")
                }
            } footer: {
                Text("Erfüllungsquote = erfüllte / fällige Einheiten. Pausen (\(s365.paused)) und bewusst ausgelassene Tage (\(s365.skipped)) zählen nicht.")
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

            Section("Kalender (26 Wochen)") {
                HeatmapGrid(range: heatRange, values: heatValues(statuses), neutral: Set(statuses.filter { $0.value == .paused || $0.value == .skipped || $0.value == .notDue || $0.value == .beforeStart }.map(\.key)),
                            tint: habit.pillar.color)
                HStack(spacing: 12) {
                    legend(color: habit.pillar.color, text: String(localized: "erfüllt"))
                    legend(color: Theme.caution.opacity(0.25), text: String(localized: "nicht erfüllt"))
                    legend(color: Theme.border.opacity(0.35), text: String(localized: "nicht fällig / Pause"))
                }
                .font(.caption2)
            }
            Section("Entwicklung") {
                let series = weeklySeries(habit, today: today, logs: logs, pauses: pauses, fw: fw)
                Chart(series) { p in
                    BarMark(x: .value("Woche", p.day.noon(), unit: .weekOfYear), y: .value("Quote", p.value))
                        .foregroundStyle(habit.pillar.color.gradient)
                }
                .chartYScale(domain: 0...100)
                .frame(height: 150)
            }
            Section("Letzte Einträge") {
                Button { logDay = today } label: { Label("Eintrag für ein Datum erfassen", systemImage: "calendar.badge.plus") }
                ForEach(logs.values.sorted { $0.day > $1.day }.prefix(30)) { log in
                    Button { logDay = log.day } label: {
                        HStack {
                            Text(Formatters.date(log.day)).foregroundStyle(Theme.textPrimary)
                            Spacer()
                            if log.state == .skipped {
                                Text("ausgelassen").foregroundStyle(Theme.textSecondary)
                            } else if habit.isCheck {
                                Image(systemName: "checkmark").foregroundStyle(Theme.positive)
                            } else {
                                Text("\(NumberText.format(log.value)) \(habit.unitLabel)")
                                    .foregroundStyle(HabitEngine.isCompleted(habit, log: log) ? Theme.positive : Theme.textSecondary)
                            }
                        }
                    }
                }
            }
            if habit.targetHistory.count > 1 {
                Section("Historie der Vorgaben") {
                    ForEach(habit.targetHistory.sorted { $0.day > $1.day }) { change in
                        LabeledContent(Formatters.date(change.day), value: "\(NumberText.format(change.target)) · \(change.schedule.summary)")
                    }
                }
            }
            Section("Details") {
                if !habit.details.isBlank { Text(habit.details) }
                LabeledContent("Säule", value: habit.pillar.label)
                if let area = store.lifeAreas.item(habit.lifeAreaID) { LabeledContent("Lebensbereich", value: area.name) }
                ForEach(habit.goalIDs.compactMap { store.goals.item($0) }) { g in
                    Label(g.title, systemImage: "target")
                }
                LabeledContent("Seit", value: Formatters.date(habit.startDay))
            }
        }
        .pothosBackground()
        .navigationTitle(habit.name)
        .toolbar { Button("Bearbeiten") { editing = true } }
        .sheet(isPresented: $editing) { NavigationStack { HabitEditorView(habit: habit) } }
        .sheet(item: Binding(get: { logDay.map { DayBox(day: $0) } }, set: { logDay = $0?.day })) { box in
            HabitLogSheet(habit: habit, day: box.day)
        }
    }

    private func rate(_ r: Double?) -> String { r.map { NumberText.percent($0) } ?? "–" }

    private func unitName(_ unit: HabitStats.StreakUnit) -> String {
        switch unit {
        case .day: return String(localized: "Tage")
        case .week: return String(localized: "Wochen")
        case .month: return String(localized: "Monate")
        }
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
            Text(text).foregroundStyle(Theme.textSecondary)
        }
    }

    private func heatValues(_ statuses: [LocalDay: HabitDayStatus]) -> [LocalDay: Double] {
        var result: [LocalDay: Double] = [:]
        for (day, s) in statuses {
            switch s {
            case .completed: result[day] = 1
            case .partial(let f): result[day] = f
            case .missed: result[day] = 0
            default: break
            }
        }
        return result
    }

    private func weeklySeries(_ habit: Habit, today: LocalDay, logs: [LocalDay: HabitLog], pauses: [PausePeriod], fw: Int) -> [ChartPoint] {
        DayRange.last(12 * 7, endingOn: today).weeks(firstWeekday: fw).compactMap { w in
            let s = HabitEngine.stats(habit, range: w, today: today, logs: logs, pauses: pauses, firstWeekday: fw)
            return s.rate.map { ChartPoint(day: w.start, value: $0 * 100) }
        }
    }
}

struct DayBox: Identifiable {
    let day: LocalDay
    var id: String { day.string }
}

// MARK: - Pauses

struct PausesView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: PausePeriod?

    var body: some View {
        let pauses = store.pauses.items.sorted { $0.startDay > $1.startDay }
        List {
            Section {
                Button { editing = PausePeriod() } label: { Label("Pause planen", systemImage: "plus") }
            } footer: {
                Text("Pausentage sind Teil langfristiger Leistungsfähigkeit. Sie erzeugen keine negativen Statistiken und unterbrechen keine Serien.")
            }
            ForEach(pauses) { p in
                Button { editing = p } label: {
                    HStack {
                        Image(systemName: p.reason.symbol).foregroundStyle(Theme.accent)
                        VStack(alignment: .leading) {
                            Text(p.reason.label).foregroundStyle(Theme.textPrimary)
                            Text("\(Formatters.date(p.startDay)) – \(Formatters.date(p.endDay))").font(.caption).foregroundStyle(Theme.textSecondary)
                            Text(p.habitIDs.isEmpty ? String(localized: "Alle Gewohnheiten") : String(localized: "\(p.habitIDs.count) Gewohnheit(en)"))
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
                .swipeActions { Button(role: .destructive) { store.delete(p, label: p.reason.label) } label: { Label("Löschen", systemImage: "trash") } }
            }
        }
        .pothosBackground()
        .navigationTitle("Pausen")
        .sheet(item: $editing) { p in NavigationStack { PauseEditor(pause: p) } }
    }
}

struct PauseEditor: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var pause: PausePeriod

    var body: some View {
        Form {
            Picker("Grund", selection: $pause.reason) {
                ForEach(PauseReason.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) }
            }
            DayField(title: String(localized: "Von"), day: $pause.startDay)
            DayField(title: String(localized: "Bis"), day: $pause.endDay)
            MultiPickerLink(title: String(localized: "Betroffene Gewohnheiten (leer = alle)"), items: Picks.habits(store), selection: $pause.habitIDs)
            TextField("Notiz", text: $pause.note, axis: .vertical)
        }
        .pothosBackground()
        .navigationTitle("Pause")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    if pause.endDay < pause.startDay {
                        let start = pause.startDay
                        pause.startDay = pause.endDay
                        pause.endDay = start
                    }
                    store.save(pause)
                    dismiss()
                }
            }
        }
    }
}
