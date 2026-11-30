import SwiftUI
import PothosKit

struct DecisionsView: View {
    @Environment(PothosStore.self) private var store
    @State private var creating = false

    var body: some View {
        let today = store.today
        let decisions = store.decisions.items.sorted { $0.day > $1.day }
        let due = decisions.filter { $0.review == nil && ($0.reviewDay.map { $0 <= today } ?? false) }
        let reviewed = decisions.compactMap(\.review)
        List {
            if !due.isEmpty {
                Section("Review fällig") {
                    ForEach(due) { d in
                        NavigationLink { DecisionEditorView(decisionID: d.id) } label: { DecisionRow(decision: d) }
                    }
                }
            }
            if reviewed.count >= 3 {
                Section {
                    let avgProcess = Double(reviewed.map(\.processQuality).reduce(0, +)) / Double(reviewed.count)
                    let avgOutcome = Double(reviewed.map(\.outcomeQuality).reduce(0, +)) / Double(reviewed.count)
                    HStack {
                        StatTile(title: String(localized: "Ø Entscheidungsqualität"), value: NumberText.format(avgProcess, maxFraction: 1))
                        StatTile(title: String(localized: "Ø Ergebnisqualität"), value: NumberText.format(avgOutcome, maxFraction: 1))
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } footer: {
                    Text("Gute Entscheidungen können schlecht ausgehen – und umgekehrt. Bewerte beides getrennt, um Muster und Denkfehler zu erkennen.")
                }
            }
            Section("Alle Entscheidungen") {
                if decisions.isEmpty {
                    EmptyHint(title: String(localized: "Noch keine Entscheidungen"), message: String(localized: "Dokumentiere bedeutende Entscheidungen, um später Erwartung und Ergebnis zu vergleichen."), symbol: "arrow.triangle.branch")
                }
                ForEach(decisions) { d in
                    NavigationLink { DecisionEditorView(decisionID: d.id) } label: { DecisionRow(decision: d) }
                        .swipeActions { Button(role: .destructive) { store.delete(d, label: d.title) } label: { Label("Löschen", systemImage: "trash") } }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Entscheidungen")
        .toolbar { Button { creating = true } label: { Image(systemName: "plus") }.accessibilityLabel("Neue Entscheidung") }
        .sheet(isPresented: $creating) { NavigationStack { DecisionEditorView(decisionID: nil).closeButton() } }
    }
}

struct DecisionRow: View {
    let decision: StrategicDecision
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(decision.title).font(.body.weight(.medium))
            HStack(spacing: 6) {
                Text(Formatters.date(decision.day))
                Text("· \(decision.status.label)")
                if let r = decision.reviewDay, decision.review == nil { Text("· Review \(Formatters.date(r))") }
            }
            .font(.caption)
            .foregroundStyle(Theme.textSecondary)
        }
    }
}

struct DecisionEditorView: View {
    let decisionID: UUID?
    @Environment(PothosStore.self) private var store
    @State private var draft = StrategicDecision()
    @State private var loaded = false
    @State private var section = 0
    @State private var exportFile: ShareFile?
    @State private var newOption = ""
    @State private var newCriterion = ""

    var body: some View {
        Form {
            Section {
                TextField("Entscheidungstitel", text: $draft.title, axis: .vertical).font(.pothosHeadline)
                DayField(title: String(localized: "Datum"), day: $draft.day)
                Picker("Status", selection: $draft.status) { ForEach(DecisionStatus.allCases) { Text($0.label).tag($0) } }
                Picker("Bereich", selection: $section) {
                    Text("Analyse").tag(0)
                    Text("Optionen").tag(1)
                    Text("Modelle").tag(2)
                    Text("Review").tag(3)
                }
                .pickerStyle(.segmented)
            }
            switch section {
            case 0:
                QuestionFields(questions: QuestionCatalog.decision, answers: $draft.answers)
                Section("Einschätzung") {
                    Picker("Reversibilität", selection: $draft.reversibility) { ForEach(Reversibility.allCases) { Text($0.label).tag($0) } }
                    VStack(alignment: .leading) {
                        Text("Persönliche Erfolgswahrscheinlichkeit: \(draft.probability.map { "\($0) %" } ?? "–")")
                        Slider(value: Binding(get: { Double(draft.probability ?? 50) }, set: { draft.probability = Int($0) }), in: 0...100, step: 5)
                    }
                    OptionalDayField(title: String(localized: "Review-Datum"), day: $draft.reviewDay, defaultDay: LocalDay.today().adding(months: 3))
                    MultiPickerLink(title: String(localized: "Betroffene Ziele"), items: Picks.goals(store), selection: $draft.goalIDs)
                }
            case 1:
                optionsSection
            case 2:
                Section {
                    Text("Wähle die Denkmodelle, die zur Entscheidung passen – keines ist Pflicht.").font(.footnote).foregroundStyle(Theme.textSecondary)
                }
                QuestionFields(questions: QuestionCatalog.decisionModels, answers: $draft.answers)
            default:
                reviewSection
            }
            Section {
                Button("Als Markdown exportieren") {
                    persist()
                    exportFile = (try? TempFiles.write(MarkdownExport.decision(draft), name: "pothos-entscheidung-\(draft.day.string).md")).map { ShareFile(url: $0) }
                }
            }
        }
        .pothosBackground()
        .navigationTitle(draft.title.isEmpty ? String(localized: "Entscheidung") : draft.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { persist() }.disabled(draft.title.isBlank) }
        }
        .sheet(item: $exportFile) { f in ActivityView(items: [f.url]) }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let id = decisionID, let d = store.decisions.item(id) {
                draft = d
                if d.review != nil || (d.reviewDay.map { $0 <= store.today } ?? false) { section = 3 }
            } else {
                draft.criteria = [DecisionCriterion(name: String(localized: "Langfristiger Nutzen"), weight: 5),
                                  DecisionCriterion(name: String(localized: "Risiko (hoch = gering)"), weight: 3),
                                  DecisionCriterion(name: String(localized: "Übereinstimmung mit Werten"), weight: 4)]
            }
        }
        .onDisappear { if !draft.title.isBlank { persist() } }
    }

    @ViewBuilder
    private var optionsSection: some View {
        Section {
            ForEach($draft.criteria) { $c in
                HStack {
                    TextField("Kriterium", text: $c.name)
                    Stepper("×\(c.weight)", value: $c.weight, in: 1...5).fixedSize()
                }
            }
            .onDelete { draft.criteria.remove(atOffsets: $0) }
            HStack {
                TextField("Neues Kriterium", text: $newCriterion)
                Button("Hinzufügen") { draft.criteria.append(DecisionCriterion(name: newCriterion.trimmed)); newCriterion = "" }.disabled(newCriterion.isBlank)
            }
        } header: {
            Text("Entscheidungsmatrix – Kriterien & Gewichte")
        }
        ForEach($draft.options) { $option in
            Section {
                TextField("Option", text: $option.title).font(.body.weight(.medium))
                TextField("Pro", text: $option.pros, axis: .vertical)
                TextField("Contra", text: $option.cons, axis: .vertical)
                ForEach(draft.criteria) { c in
                    Stepper("\(c.name): \(option.scores[c.id.uuidString].map(String.init) ?? "–")/10",
                            value: Binding(get: { option.scores[c.id.uuidString] ?? 5 }, set: { $option.wrappedValue.scores[c.id.uuidString] = $0 }), in: 0...10)
                }
                Toggle("Gewählte Option", isOn: Binding(get: { draft.chosenOptionID == option.id }, set: { draft.chosenOptionID = $0 ? option.id : nil }))
            } header: {
                HStack {
                    Text(option.title.isEmpty ? String(localized: "Option") : option.title)
                    Spacer()
                    if let score = draft.matrixScore(for: option) { Text("\(Int(score.rounded()))/100").monospacedDigit() }
                }
            }
        }
        Section {
            HStack {
                TextField("Neue Option", text: $newOption)
                Button("Hinzufügen") { draft.options.append(DecisionOption(title: newOption.trimmed)); newOption = "" }.disabled(newOption.isBlank)
            }
            if !draft.options.isEmpty {
                Button("Letzte Option entfernen", role: .destructive) { _ = draft.options.popLast() }
            }
        } footer: {
            Text("Matrix-Score = gewichtete Bewertung 0–100. Er unterstützt das Denken, ersetzt aber nicht dein Urteil.")
        }
    }

    @ViewBuilder
    private var reviewSection: some View {
        let review = Binding<DecisionReview>(get: { draft.review ?? DecisionReview() }, set: { draft.review = $0 })
        Section {
            if !(draft.answers["expectedOutcome"] ?? "").isBlank {
                LabeledContent("Erwartet") { Text(draft.answers["expectedOutcome"] ?? "") }
            }
            if let p = draft.probability { LabeledContent("Geschätzte Wahrscheinlichkeit", value: "\(p) %") }
        } header: {
            Text("Ursprüngliche Erwartung")
        }
        Section {
            LongTextField(title: String(localized: "Tatsächliches Ergebnis"), text: review.actualOutcome)
            TriStatePicker(title: String(localized: "Entsprach das Ergebnis der Erwartung?"), value: review.expectationMatched)
            Stepper("Entscheidungsqualität: \(review.wrappedValue.processQuality)/10", value: review.processQuality, in: 1...10)
            Stepper("Ergebnisqualität: \(review.wrappedValue.outcomeQuality)/10", value: review.outcomeQuality, in: 1...10)
            LongTextField(title: String(localized: "Was lerne ich daraus?"), text: review.lessons)
            LongTextField(title: String(localized: "Erkannte Denkfehler / Muster"), text: review.biases, prompt: String(localized: "z. B. Bestätigungsfehler, Überoptimismus, Sunk Cost"))
            Button("Review abschließen") {
                var r = draft.review ?? DecisionReview()
                r.day = store.today
                draft.review = r
                draft.status = .reviewed
                persist()
            }
        } header: {
            Text("Review – Qualität der Entscheidung getrennt vom Ergebnis")
        }
    }

    private func persist() {
        guard !draft.title.isBlank else { return }
        if draft.chosenOptionID != nil && draft.status == .open { draft.status = .decided }
        draft.updatedAt = Date()
        store.save(draft)
    }
}
