import SwiftUI
import PothosKit

struct KnowledgeListView: View {
    @Environment(PothosStore.self) private var store
    @State private var query = ""
    @State private var tag: String?
    @State private var kind: KnowledgeKind?
    @State private var favoritesOnly = false
    @State private var creating = false
    @State private var exportFile: ShareFile?

    var body: some View {
        let due = store.knowledgeDue(on: store.today)
        let entries = store.knowledge.items.filter(matches).sorted { $0.createdAt > $1.createdAt }
        let tags = Array(Set(store.knowledge.items.flatMap(\.tags))).sorted()
        List {
            if !due.isEmpty {
                Section {
                    NavigationLink { KnowledgeReviewView() } label: {
                        HubRow(title: String(localized: "Wiederholung fällig"), subtitle: String(localized: "\(due.count) Erkenntnis(se) erneut betrachten"), symbol: "arrow.triangle.2.circlepath", badge: "\(due.count)")
                    }
                }
            }
            if !tags.isEmpty {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(tags, id: \.self) { t in
                                Button("#\(t)") { tag = tag == t ? nil : t }
                                    .font(.caption)
                                    .buttonStyle(.bordered)
                                    .tint(tag == t ? Theme.accent : Theme.textSecondary)
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                }
            }
            Section {
                if entries.isEmpty {
                    EmptyHint(title: String(localized: "Noch keine Erkenntnisse"), message: String(localized: "Ideen, Zitate, Modelle, Prinzipien – alles, was dein Denken prägt."), symbol: "lightbulb")
                }
                ForEach(entries) { e in
                    NavigationLink { KnowledgeDetailView(entryID: e.id) } label: { KnowledgeRow(entry: e) }
                        .swipeActions { Button(role: .destructive) { store.delete(e, label: e.title) } label: { Label("Löschen", systemImage: "trash") } }
                }
            }
        }
        .pothosBackground()
        .searchable(text: $query, prompt: "Volltextsuche")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Art", selection: $kind) {
                        Text("Alle Arten").tag(KnowledgeKind?.none)
                        ForEach(KnowledgeKind.allCases) { Text($0.label).tag(KnowledgeKind?.some($0)) }
                    }
                    Toggle("Nur Favoriten", isOn: $favoritesOnly)
                    Button("Als Markdown exportieren") {
                        exportFile = (try? TempFiles.write(MarkdownExport.knowledge(entries, bookTitle: { store.books.item($0)?.title }), name: "pothos-wissen.md")).map { ShareFile(url: $0) }
                    }
                } label: { Image(systemName: "line.3.horizontal.decrease.circle") }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { creating = true } label: { Image(systemName: "plus") }.accessibilityLabel("Erkenntnis hinzufügen")
            }
        }
        .sheet(isPresented: $creating) { NavigationStack { KnowledgeEditorView(entry: nil) } }
        .sheet(item: $exportFile) { f in ActivityView(items: [f.url]) }
    }

    private func matches(_ e: KnowledgeEntry) -> Bool {
        if let tag, !e.tags.contains(tag) { return false }
        if let kind, e.kind != kind { return false }
        if favoritesOnly && !e.isFavorite { return false }
        if !query.isEmpty {
            let book = store.books.item(e.bookID)?.title ?? ""
            return TextSearch.matches(query, [e.title, e.body, e.source, book] + e.tags)
        }
        return true
    }
}

struct KnowledgeRow: View {
    let entry: KnowledgeEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(entry.kind.label, systemImage: entry.kind.symbol).font(.caption2.weight(.semibold)).foregroundStyle(Theme.accent)
                Spacer()
                if entry.isFavorite { Image(systemName: "star.fill").font(.caption2).foregroundStyle(Theme.accent) }
            }
            Text(entry.title.isBlank ? String(entry.body.prefix(80)) : entry.title).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary)
            if !entry.body.isBlank && !entry.title.isBlank {
                Text(entry.body).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(2)
            }
            if !entry.tags.isEmpty {
                Text(entry.tags.map { "#\($0)" }.joined(separator: " ")).font(.caption2).foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

struct KnowledgeEditorView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: KnowledgeEntry

    init(entry: KnowledgeEntry?) {
        _draft = State(initialValue: entry ?? KnowledgeEntry())
    }

    var body: some View {
        Form {
            Section {
                Picker("Art", selection: $draft.kind) { ForEach(KnowledgeKind.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) } }
                TextField("Titel", text: $draft.title, axis: .vertical)
                LongTextField(title: String(localized: "Inhalt"), text: $draft.body, minLines: 5)
                TextField("Quelle / Urheber (optional)", text: $draft.source)
                Toggle("Favorit", isOn: $draft.isFavorite)
            }
            Section("Tags") { TagEditor(tags: $draft.tags, suggestions: store.allTags) }
            Section {
                Picker("Erneut betrachten", selection: $draft.reviewInterval) { ForEach(ReviewInterval.allCases) { Text($0.label).tag($0) } }
            } footer: {
                Text("Optionale Wiederholung, um ältere Erkenntnisse erneut zu reflektieren.")
            }
            Section("Verknüpfungen") {
                SinglePickerLink(title: String(localized: "Buch"), items: Picks.books(store), selection: $draft.bookID)
                MultiPickerLink(title: String(localized: "Ziele"), items: Picks.goals(store), selection: $draft.goalIDs)
                MultiPickerLink(title: String(localized: "Charaktereigenschaften"), items: Picks.traits(store), selection: $draft.traitIDs)
                MultiPickerLink(title: String(localized: "Lebensbereiche"), items: Picks.areas(store), selection: $draft.lifeAreaIDs)
                MultiPickerLink(title: String(localized: "Andere Erkenntnisse"), items: Picks.knowledge(store, excluding: draft.id), selection: $draft.linkedEntryIDs)
            }
        }
        .pothosBackground()
        .navigationTitle(draft.title.isEmpty ? String(localized: "Erkenntnis") : draft.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    store.saveKnowledge(draft)
                    if let habit = store.habits.items.first(where: { $0.templateKey == "insight" && !$0.isArchived }),
                       store.habitLog(habitID: habit.id, day: store.today) == nil {
                        store.setHabitValue(habit, day: store.today, value: 1)
                    }
                    dismiss()
                }
                .disabled(draft.title.isBlank && draft.body.isBlank)
            }
        }
    }
}

struct KnowledgeDetailView: View {
    let entryID: UUID
    @Environment(PothosStore.self) private var store
    @State private var editing = false
    @State private var makeGoal = false
    @State private var makeHabit = false
    @State private var taskCreated = false

    var body: some View {
        if let e = store.knowledge.item(entryID) {
            List {
                Section {
                    Label(e.kind.label, systemImage: e.kind.symbol).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                    if !e.title.isBlank { Text(e.title).font(.pothosTitle3) }
                    Text(e.body).font(e.kind == .quote ? .pothosQuote : .body)
                    if !e.source.isBlank { Text(e.source).font(.caption).foregroundStyle(Theme.textSecondary) }
                    if !e.tags.isEmpty { Text(e.tags.map { "#\($0)" }.joined(separator: " ")).font(.caption).foregroundStyle(Theme.textSecondary) }
                }
                Section {
                    Button { makeGoal = true } label: { Label("Ziel daraus erstellen", systemImage: "target") }
                    Button { makeHabit = true } label: { Label("Gewohnheit daraus ableiten", systemImage: "checklist") }
                    Button {
                        var item = ActionItem()
                        item.title = e.title.isBlank ? String(e.body.prefix(60)) : e.title
                        item.knowledgeID = e.id
                        item.dueDay = store.today.adding(days: 3)
                        store.save(item)
                        var x = e
                        x.derivedIDs.append(item.id)
                        store.saveKnowledge(x)
                        taskCreated = true
                    } label: { Label("Aufgabe daraus erstellen", systemImage: "checkmark.square") }
                    if taskCreated { Text("Aufgabe angelegt.").font(.caption).foregroundStyle(Theme.positive) }
                } header: {
                    Text("Wissen → Handlung")
                }
                let links = e.linkedEntryIDs.compactMap { store.knowledge.item($0) }
                let goals = e.goalIDs.compactMap { store.goals.item($0) }
                if e.bookID != nil || !links.isEmpty || !goals.isEmpty {
                    Section("Verknüpfungen") {
                        if let b = store.books.item(e.bookID) {
                            NavigationLink { BookDetailView(bookID: b.id) } label: { Label(b.title, systemImage: "book") }
                        }
                        ForEach(goals) { g in NavigationLink { GoalDetailView(goalID: g.id) } label: { Label(g.title, systemImage: "target") } }
                        ForEach(links) { l in NavigationLink { KnowledgeDetailView(entryID: l.id) } label: { Label(l.title, systemImage: l.kind.symbol) } }
                    }
                }
                Section {
                    LabeledContent("Erstellt", value: Formatters.dateTime(e.createdAt))
                    if let next = e.nextReviewDay { LabeledContent("Nächste Wiederholung", value: Formatters.date(next)) }
                    if let last = e.lastReviewedDay { LabeledContent("Zuletzt betrachtet", value: Formatters.date(last)) }
                }
            }
            .pothosBackground()
            .navigationTitle(e.kind.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bearbeiten") { editing = true } }
            .sheet(isPresented: $editing) { NavigationStack { KnowledgeEditorView(entry: e) } }
            .sheet(isPresented: $makeGoal) { NavigationStack { GoalEditorView(goal: nil, title: e.title, motivation: e.body) } }
            .sheet(isPresented: $makeHabit) {
                NavigationStack { HabitEditorView(habit: { var h = Habit(); h.name = e.title; h.pillar = .aristotle; return h }()) }
            }
        }
    }
}

/// Spaced revisiting of older insights.
struct KnowledgeReviewView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let due = store.knowledgeDue(on: store.today)
        List {
            if due.isEmpty {
                EmptyHint(title: String(localized: "Alles betrachtet"), message: String(localized: "Aktuell sind keine Erkenntnisse zur Wiederholung fällig."), symbol: "checkmark.seal")
            }
            ForEach(due) { e in
                Section {
                    Text(e.title).font(.pothosHeadline)
                    Text(e.body).font(e.kind == .quote ? .pothosQuote : .body)
                    HStack {
                        Button("Betrachtet") { store.markKnowledgeReviewed(e) }.buttonStyle(.borderedProminent)
                        Button("Keine weitere Wiederholung") {
                            var x = e
                            x.reviewInterval = .none
                            x.nextReviewDay = nil
                            x.lastReviewedDay = store.today
                            store.save(x)
                        }
                        .buttonStyle(.bordered)
                    }
                    .font(.caption)
                } header: {
                    Text(e.kind.label)
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Wiederholung")
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fertig") { dismiss() } } }
    }
}
