import SwiftUI
import Charts
import PothosKit

/// Optional financial independence area – manual data only, no banking.
/// Protected by Face ID / passcode if enabled (default: on).
struct FinanceView: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppLockManager.self) private var lock

    var body: some View {
        Group {
            if store.settings.financeLockEnabled && lock.canAuthenticate && !lock.financeUnlocked {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield").font(.system(size: 44)).foregroundStyle(Theme.accent)
                    Text("Finanzdaten sind geschützt").font(.pothosTitle3)
                    Text("Entsperre mit \(lock.biometryLabel), um deine Finanzen zu sehen.").font(.subheadline).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
                    Button("Entsperren") { Task { await lock.unlockFinance() } }.buttonStyle(.borderedProminent)
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.background.ignoresSafeArea())
                .task { await lock.unlockFinance() }
            } else {
                FinanceContent()
            }
        }
        .navigationTitle("Finanzen")
        .onDisappear { lock.lockFinance() }
    }
}

struct FinanceContent: View {
    @Environment(PothosStore.self) private var store
    @State private var editingGoal: FinancialGoal?
    @State private var addingSnapshot = false
    @State private var scenario = ScenarioInput()

    var body: some View {
        let settings = store.settings
        let code = settings.currencyCode
        let snapshots = store.financialSnapshots.items.sorted { $0.day < $1.day }
        let latest = snapshots.last
        let fiNumber = FinanceCalculator.independenceNumber(annualExpenses: settings.annualExpenses, withdrawalRate: settings.safeWithdrawalRate)
        List {
            Section {
                InfoBanner(text: String(localized: "Alle Berechnungen sind hypothetische Szenarien auf Basis deiner Annahmen – keine Prognosen und keine garantierten Ergebnisse. Keine Anlageberatung."), symbol: "exclamationmark.shield")
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            Section("Vermögensentwicklung") {
                if let latest {
                    LabeledContent("Nettovermögen (\(Formatters.date(latest.day)))", value: NumberText.currency(latest.netWorth, code: code))
                }
                if snapshots.count >= 2 {
                    Chart(snapshots) { s in
                        LineMark(x: .value("Datum", s.day.noon()), y: .value("Nettovermögen", s.netWorth))
                        AreaMark(x: .value("Datum", s.day.noon()), y: .value("Nettovermögen", s.netWorth))
                            .foregroundStyle(Theme.accent.opacity(0.15))
                    }
                    .foregroundStyle(Theme.accent)
                    .frame(height: 160)
                }
                Button { addingSnapshot = true } label: { Label("Vermögensstand erfassen", systemImage: "plus") }
                if !snapshots.isEmpty {
                    NavigationLink("Alle Stände (\(snapshots.count))") { SnapshotListView() }
                }
            }
            Section {
                NumberField(title: String(localized: "Jährliche Lebenshaltungskosten"), value: Binding(get: { settings.annualExpenses > 0 ? settings.annualExpenses : nil }, set: { v in store.updateSettings { $0.annualExpenses = max(0, v ?? 0) } }), unit: code)
                NumberField(title: String(localized: "Entnahmerate"), value: Binding(get: { settings.safeWithdrawalRate * 100 }, set: { v in store.updateSettings { $0.safeWithdrawalRate = max(0.1, v ?? 3.5) / 100 } }), unit: "%")
                if let fiNumber {
                    LabeledContent("Benötigtes Kapital (hypothetisch)", value: NumberText.currency(fiNumber, code: code))
                    if let latest {
                        ProgressBar(value: latest.netWorth / fiNumber)
                        Text("\(NumberText.percent(min(1, max(0, latest.netWorth / fiNumber)))) erreicht").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
            } header: {
                Text("Finanzielle Unabhängigkeit")
            } footer: {
                Text("Kapital = jährliche Kosten ÷ Entnahmerate. Eine vereinfachte Faustregel.")
            }
            Section("Finanzielle Ziele") {
                ForEach(store.financialGoals.items.sorted { $0.sortIndex < $1.sortIndex }) { g in
                    Button { editingGoal = g } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(g.title).foregroundStyle(Theme.textPrimary)
                                Spacer()
                                if g.isAchieved { Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.accent) }
                            }
                            ProgressBar(value: g.progress)
                            Text("\(NumberText.currency(g.currentAmount, code: code)) / \(NumberText.currency(g.targetAmount, code: code)) · \(g.kind.label)")
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .swipeActions { Button(role: .destructive) { store.delete(g, label: g.title) } label: { Label("Löschen", systemImage: "trash") } }
                }
                Button { editingGoal = FinancialGoal() } label: { Label("Finanzziel hinzufügen", systemImage: "plus") }
            }
            ScenarioSection(input: $scenario, code: code, target: fiNumber)
        }
        .pothosBackground()
        .sheet(item: $editingGoal) { g in NavigationStack { FinancialGoalEditor(goal: g) } }
        .sheet(isPresented: $addingSnapshot) { NavigationStack { SnapshotEditor(snapshot: FinancialSnapshot()) } }
        .onAppear {
            if let latest = store.financialSnapshots.items.max(by: { $0.day < $1.day }), scenario.startCapital == ScenarioInput().startCapital {
                scenario.startCapital = max(0, latest.netWorth)
            }
        }
    }
}

struct ScenarioSection: View {
    @Binding var input: ScenarioInput
    let code: String
    let target: Double?

    var body: some View {
        let points = FinanceCalculator.project(input)
        let last = points.last
        Section {
            NumberField(title: String(localized: "Startkapital"), value: Binding(get: { input.startCapital }, set: { input.startCapital = max(0, $0 ?? 0) }), unit: code)
            NumberField(title: String(localized: "Monatliche Sparrate"), value: Binding(get: { input.monthlySaving }, set: { input.monthlySaving = max(0, $0 ?? 0) }), unit: code)
            Stepper("Zeitraum: \(input.years) Jahre", value: $input.years, in: 1...60)
            NumberField(title: String(localized: "Erwartete Rendite p. a."), value: Binding(get: { input.annualReturn * 100 }, set: { input.annualReturn = ($0 ?? 0) / 100 }), unit: "%")
            NumberField(title: String(localized: "Inflation p. a."), value: Binding(get: { input.inflation * 100 }, set: { input.inflation = ($0 ?? 0) / 100 }), unit: "%")
            NumberField(title: String(localized: "Steigerung der Sparrate p. a."), value: Binding(get: { input.savingGrowth * 100 }, set: { input.savingGrowth = ($0 ?? 0) / 100 }), unit: "%")
            Chart(points) { p in
                LineMark(x: .value("Jahr", p.year), y: .value("Wert", p.nominal), series: .value("Reihe", "nominal"))
                    .foregroundStyle(by: .value("Reihe", String(localized: "Nominal")))
                LineMark(x: .value("Jahr", p.year), y: .value("Wert", p.real), series: .value("Reihe", "real"))
                    .foregroundStyle(by: .value("Reihe", String(localized: "Real (Kaufkraft heute)")))
                LineMark(x: .value("Jahr", p.year), y: .value("Wert", p.contributed), series: .value("Reihe", "eingezahlt"))
                    .foregroundStyle(by: .value("Reihe", String(localized: "Eingezahlt")))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
            .frame(height: 200)
            if let last {
                LabeledContent("Nominal nach \(input.years) J.", value: NumberText.currency(last.nominal, code: code))
                LabeledContent("Real (heutige Kaufkraft)", value: NumberText.currency(last.real, code: code))
                LabeledContent("Eingezahlt", value: NumberText.currency(last.contributed, code: code))
            }
            if let target, let years = FinanceCalculator.yearsToReach(target, input: input) {
                Text("Im Szenario würde das Kapitalziel (real) nach etwa \(years) Jahren erreicht.").font(.caption).foregroundStyle(Theme.textSecondary)
            }
        } header: {
            Text("Szenariorechner")
        } footer: {
            Text("Hypothetisches Szenario mit konstanten Annahmen. Tatsächliche Renditen schwanken und können negativ sein.")
        }
    }
}

struct SnapshotListView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: FinancialSnapshot?

    var body: some View {
        let code = store.settings.currencyCode
        List {
            ForEach(store.financialSnapshots.items.sorted { $0.day > $1.day }) { s in
                Button { editing = s } label: {
                    LabeledContent(Formatters.date(s.day), value: NumberText.currency(s.netWorth, code: code))
                }
                .swipeActions { Button(role: .destructive) { store.delete(s, label: Formatters.date(s.day)) } label: { Label("Löschen", systemImage: "trash") } }
            }
        }
        .pothosBackground()
        .navigationTitle("Vermögensstände")
        .sheet(item: $editing) { s in NavigationStack { SnapshotEditor(snapshot: s) } }
    }
}

struct SnapshotEditor: View {
    @State var snapshot: FinancialSnapshot
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let code = store.settings.currencyCode
        Form {
            DayField(title: String(localized: "Stichtag"), day: $snapshot.day)
            NumberField(title: String(localized: "Liquidität"), value: Binding(get: { snapshot.cash }, set: { snapshot.cash = $0 ?? 0 }), unit: code)
            NumberField(title: String(localized: "Investments"), value: Binding(get: { snapshot.investments }, set: { snapshot.investments = $0 ?? 0 }), unit: code)
            NumberField(title: String(localized: "Sonstige Vermögenswerte"), value: Binding(get: { snapshot.otherAssets }, set: { snapshot.otherAssets = $0 ?? 0 }), unit: code)
            NumberField(title: String(localized: "Verbindlichkeiten"), value: Binding(get: { snapshot.liabilities }, set: { snapshot.liabilities = $0 ?? 0 }), unit: code)
            NumberField(title: String(localized: "Monatliche Ausgaben (optional)"), value: $snapshot.monthlyExpenses, unit: code)
            LabeledContent("Nettovermögen", value: NumberText.currency(snapshot.netWorth, code: code))
            TextField("Notiz", text: $snapshot.note, axis: .vertical)
        }
        .pothosBackground()
        .navigationTitle("Vermögensstand")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    store.save(snapshot)
                    if let habit = store.habits.items.first(where: { $0.templateKey == "finances" && !$0.isArchived }),
                       store.habitLog(habitID: habit.id, day: store.today) == nil {
                        store.setHabitValue(habit, day: store.today, value: 1)
                    }
                    dismiss()
                }
            }
        }
    }
}

struct FinancialGoalEditor: View {
    @State var goal: FinancialGoal
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let code = store.settings.currencyCode
        Form {
            TextField("Titel", text: $goal.title)
            Picker("Art", selection: $goal.kind) { ForEach(FinancialGoalKind.allCases) { Text($0.label).tag($0) } }
            NumberField(title: String(localized: "Zielbetrag"), value: Binding(get: { goal.targetAmount }, set: { goal.targetAmount = max(0, $0 ?? 0) }), unit: code)
            NumberField(title: String(localized: "Aktueller Betrag"), value: Binding(get: { goal.currentAmount }, set: { goal.currentAmount = max(0, $0 ?? 0) }), unit: code)
            NumberField(title: String(localized: "Monatlicher Beitrag"), value: Binding(get: { goal.monthlyContribution }, set: { goal.monthlyContribution = max(0, $0 ?? 0) }), unit: code)
            OptionalDayField(title: String(localized: "Zieldatum"), day: $goal.targetDay)
            if goal.monthlyContribution > 0 && goal.targetAmount > goal.currentAmount {
                let months = Int(((goal.targetAmount - goal.currentAmount) / goal.monthlyContribution).rounded(.up))
                Text("Ohne Rendite in ca. \(months) Monaten erreichbar (hypothetisch).").font(.caption).foregroundStyle(Theme.textSecondary)
            }
            Toggle("Erreicht", isOn: $goal.isAchieved)
            LongTextField(title: String(localized: "Notizen"), text: $goal.notes)
        }
        .pothosBackground()
        .navigationTitle("Finanzziel")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(goal); dismiss() }.disabled(goal.title.isBlank) }
        }
    }
}
