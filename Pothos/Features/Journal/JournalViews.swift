import SwiftUI
import PhotosUI
import PothosKit

/// Hub of the "Chronik" tab.
struct ChronicleView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let dueReviews = ReviewKind.allCases.filter { ReviewEngine.isDue($0, store: store) }
        let memories = ReviewEngine.onThisDay(store: store)
        NavigationStack {
            List {
                Section {
                    NavigationLink { JournalView() } label: {
                        HubRow(title: String(localized: "Journal"), subtitle: (store.journal.items.count == 1 ? String(localized: "1 Eintrag") : String(localized: "\(store.journal.items.count) Einträge")) + " · " + String(localized: "Zeitleiste & Kalender"), symbol: "book.pages")
                    }
                    .accessibilityIdentifier("journalLink")
                    NavigationLink { OnThisDayView() } label: {
                        HubRow(title: String(localized: "An diesem Tag"), subtitle: memories.isEmpty ? String(localized: "Erinnerungen erscheinen mit der Zeit") : String(localized: "\(memories.count) Erinnerung(en)"),
                               symbol: "clock.arrow.2.circlepath", badge: memories.isEmpty ? nil : "\(memories.count)")
                    }
                    NavigationLink { CheckInHistoryView() } label: {
                        HubRow(title: String(localized: "Check-in-Verlauf"), subtitle: String(localized: "Morgen- und Abendrituale"), symbol: "sunrise")
                    }
                }
                Section {
                    NavigationLink { ReviewsView() } label: {
                        HubRow(title: String(localized: "Reviews"), subtitle: String(localized: "Woche · Monat · Quartal · Jahr"), symbol: "calendar.badge.checkmark",
                               badge: dueReviews.isEmpty ? nil : "\(dueReviews.count)")
                    }
                    NavigationLink { AnalyticsView() } label: {
                        HubRow(title: String(localized: "Analytik"), subtitle: String(localized: "Scores, Trends, Verteilungen"), symbol: "chart.xyaxis.line")
                    }
                    NavigationLink { AnnualReportView(year: store.today.year) } label: {
                        HubRow(title: String(localized: "Jahresbericht \(String(store.today.year))"), subtitle: String(localized: "Persönlicher Geschäftsbericht · PDF & Markdown"), symbol: "doc.richtext")
                    }
                }
            }
            .pothosBackground()
            .navigationTitle("Chronik")
        }
    }
}

// MARK: - Journal

struct JournalView: View {
    @Environment(PothosStore.self) private var store
    @State private var mode = 0
    @State private var query = ""
    @State private var kind: JournalKind?
    @State private var favoritesOnly = false
    @State private var creating = false
    @State private var exportFile: ShareFile?
    @State private var month = LocalDay.today().startOfMonth
    @State private var selectedDay: LocalDay?

    var body: some View {
        let entries = store.journal.items.filter(matches).sorted { ($0.day, $0.createdAt) > ($1.day, $1.createdAt) }
        VStack(spacing: 0) {
            Picker("Ansicht", selection: $mode) {
                Text("Zeitleiste").tag(0)
                Text("Kalender").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            if mode == 0 {
                List {
                    if entries.isEmpty {
                        EmptyHint(title: String(localized: "Keine Einträge"), message: String(localized: "Halte Gedanken, Meilensteine, Erfolge und Rückschläge fest."), symbol: "square.and.pencil")
                    }
                    ForEach(groupedByMonth(entries)) { group in
                        Section(Formatters.monthYear(group.month)) {
                            ForEach(group.entries) { e in
                                NavigationLink { JournalEntryDetail(entryID: e.id) } label: { JournalRow(entry: e) }
                                    .swipeActions { Button(role: .destructive) { store.delete(e, label: e.title) } label: { Label("Löschen", systemImage: "trash") } }
                            }
                        }
                    }
                }
                .pothosBackground()
            } else {
                JournalCalendar(month: $month, selectedDay: $selectedDay, entries: entries)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .searchable(text: $query, prompt: "Volltextsuche")
        .navigationTitle("Journal")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Art", selection: $kind) {
                        Text("Alle Arten").tag(JournalKind?.none)
                        ForEach(JournalKind.allCases) { Text($0.label).tag(JournalKind?.some($0)) }
                    }
                    Toggle("Nur Favoriten", isOn: $favoritesOnly)
                    Button("Gefilterte Einträge als Markdown exportieren") {
                        exportFile = (try? TempFiles.write(MarkdownExport.journal(entries), name: "pothos-journal.md")).map { ShareFile(url: $0) }
                    }
                } label: { Image(systemName: "line.3.horizontal.decrease.circle") }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { creating = true } label: { Image(systemName: "square.and.pencil") }
                    .accessibilityLabel("Neuer Eintrag")
                    .accessibilityIdentifier("newJournalEntry")
            }
        }
        .sheet(isPresented: $creating) { NavigationStack { JournalEditorView(entry: nil, day: selectedDay) } }
        .sheet(item: $exportFile) { f in ActivityView(items: [f.url]) }
    }

    private func matches(_ e: JournalEntry) -> Bool {
        if let kind, e.kind != kind { return false }
        if favoritesOnly && !e.isFavorite { return false }
        if !query.isEmpty { return TextSearch.matches(query, [e.title, e.body] + e.tags) }
        return true
    }

    private func groupedByMonth(_ entries: [JournalEntry]) -> [MonthGroup] {
        let groups = Dictionary(grouping: entries, by: { $0.day.startOfMonth })
        return groups.keys.sorted(by: >).map { MonthGroup(month: $0, entries: groups[$0] ?? []) }
    }
}

struct MonthGroup: Identifiable {
    let month: LocalDay
    let entries: [JournalEntry]
    var id: String { month.string }
}

struct JournalRow: View {
    let entry: JournalEntry
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: entry.kind.symbol).foregroundStyle(Theme.accent).frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(entry.title.isBlank ? entry.kind.label : entry.title).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary)
                    if entry.isFavorite { Image(systemName: "star.fill").font(.caption2).foregroundStyle(Theme.accent) }
                }
                Text(entry.body).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(2)
                Text("\(Formatters.date(entry.day)) · \(entry.kind.label)").font(.caption2).foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
            if !entry.imageFiles.isEmpty { Image(systemName: "photo").font(.caption).foregroundStyle(Theme.textSecondary) }
        }
    }
}

struct JournalCalendar: View {
    @Binding var month: LocalDay
    @Binding var selectedDay: LocalDay?
    let entries: [JournalEntry]
    @Environment(PothosStore.self) private var store

    var body: some View {
        let byDay = Dictionary(grouping: entries, by: \.day)
        let first = month.startOfMonth
        let offset = first.isoWeekday - 1
        let days = (0..<first.daysInMonth).map { first.adding(days: $0) }
        let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        let mondayFirst = Array(symbols[1...]) + [symbols[0]]
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Button { month = month.adding(months: -1) } label: { Image(systemName: "chevron.left") }
                    Spacer()
                    Text(Formatters.monthYear(month)).font(.pothosHeadline)
                    Spacer()
                    Button { month = month.adding(months: 1) } label: { Image(systemName: "chevron.right") }
                }
                .padding(.horizontal)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                    ForEach(mondayFirst.indices, id: \.self) { i in
                        Text(mondayFirst[i]).font(.caption2).foregroundStyle(Theme.textSecondary)
                    }
                    ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(height: 40) }
                    ForEach(days, id: \.self) { day in
                        let count = byDay[day]?.count ?? 0
                        let hasCheckIn = store.morning(for: day) != nil || store.evening(for: day) != nil
                        Button { selectedDay = day } label: {
                            VStack(spacing: 3) {
                                Text("\(day.day)")
                                    .font(.subheadline.weight(day == store.today ? .bold : .regular))
                                    .foregroundStyle(day == selectedDay ? Color.black : Theme.textPrimary)
                                HStack(spacing: 2) {
                                    if count > 0 { Circle().fill(Theme.accent).frame(width: 5, height: 5) }
                                    if hasCheckIn { Circle().fill(Pillar.aurelius.color).frame(width: 5, height: 5) }
                                }
                                .frame(height: 5)
                            }
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(day == selectedDay ? Theme.accent : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(Formatters.date(day)))
                        .accessibilityValue(Text("\(count) Einträge"))
                    }
                }
                .padding(.horizontal)
                if let day = selectedDay {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(Formatters.weekdayDate(day)).font(.pothosHeadline)
                        if let mission = store.dailyPlan(for: day)?.mission, !mission.isBlank {
                            QuoteBlock(text: mission, source: String(localized: "Tagesmission"))
                        }
                        ForEach(byDay[day] ?? []) { e in
                            NavigationLink { JournalEntryDetail(entryID: e.id) } label: { JournalRow(entry: e) }
                                .buttonStyle(.plain)
                        }
                        if store.morning(for: day) != nil || store.evening(for: day) != nil {
                            NavigationLink { CheckInDayDetail(day: day) } label: { Label("Check-ins dieses Tages", systemImage: "sunrise") }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
    }
}

struct JournalEditorView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: JournalEntry
    @State private var photos: [PhotosPickerItem] = []

    init(entry: JournalEntry?, day: LocalDay? = nil, kind: JournalKind = .free) {
        var e = entry ?? JournalEntry()
        if entry == nil {
            e.day = day ?? .today()
            e.kind = kind
        }
        _draft = State(initialValue: e)
    }

    var body: some View {
        Form {
            Section {
                Picker("Art", selection: $draft.kind) { ForEach(JournalKind.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) } }
                DayField(title: String(localized: "Datum"), day: $draft.day)
                TextField("Titel (optional)", text: $draft.title)
                LongTextField(title: String(localized: "Was beschäftigt dich?"), text: $draft.body, minLines: 8)
                    .accessibilityIdentifier("journalBody")
                Toggle("Favorit", isOn: $draft.isFavorite)
            }
            Section("Tags") { TagEditor(tags: $draft.tags, suggestions: store.allTags) }
            Section("Bilder") {
                if !draft.imageFiles.isEmpty {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(draft.imageFiles, id: \.self) { name in
                                if let img = MediaStore.image(name) {
                                    Image(uiImage: img).resizable().scaledToFill().frame(width: 90, height: 90).clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(alignment: .topTrailing) {
                                            Button { draft.imageFiles.removeAll { $0 == name } } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.white) }
                                                .padding(4)
                                        }
                                }
                            }
                        }
                    }
                }
                PhotosPicker(selection: $photos, maxSelectionCount: 6, matching: .images) { Label("Bilder hinzufügen", systemImage: "photo.on.rectangle") }
            }
            Section("Verknüpfungen") {
                MultiPickerLink(title: String(localized: "Ziele"), items: Picks.goals(store), selection: $draft.goalIDs)
                MultiPickerLink(title: String(localized: "Bücher"), items: Picks.books(store), selection: $draft.bookIDs)
            }
        }
        .pothosBackground()
        .navigationTitle(draft.kind.label)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    draft.updatedAt = Date()
                    store.save(draft)
                    dismiss()
                }
                .disabled(draft.body.isBlank && draft.title.isBlank)
                .accessibilityIdentifier("saveJournal")
            }
        }
        .onChange(of: photos) { _, items in
            Task {
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self), let name = try? MediaStore.saveImage(data, prefix: "journal") {
                        draft.imageFiles.append(name)
                    }
                }
                photos = []
            }
        }
    }
}

struct JournalEntryDetail: View {
    let entryID: UUID
    @Environment(PothosStore.self) private var store
    @State private var editing = false
    @State private var exportFile: ShareFile?

    var body: some View {
        if let e = store.journal.item(entryID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Label(e.kind.label, systemImage: e.kind.symbol).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                    Text(e.title.isBlank ? Formatters.weekdayDate(e.day) : e.title).font(.pothosTitle)
                    Text(Formatters.weekdayDate(e.day)).font(.caption).foregroundStyle(Theme.textSecondary)
                    Text(e.body).font(.body).foregroundStyle(Theme.textPrimary).textSelection(.enabled)
                    ForEach(e.imageFiles, id: \.self) { name in
                        if let img = MediaStore.image(name) {
                            Image(uiImage: img).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    if !e.tags.isEmpty { Text(e.tags.map { "#\($0)" }.joined(separator: " ")).font(.caption).foregroundStyle(Theme.textSecondary) }
                    ForEach(e.goalIDs.compactMap { store.goals.item($0) }) { g in Label(g.title, systemImage: "target").font(.subheadline) }
                    ForEach(e.bookIDs.compactMap { store.books.item($0) }) { b in Label(b.title, systemImage: "book").font(.subheadline) }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Bearbeiten") { editing = true }
                        Button(e.isFavorite ? "Kein Favorit" : "Als Favorit markieren") { var x = e; x.isFavorite.toggle(); store.save(x) }
                        Button("Als Markdown teilen") {
                            exportFile = (try? TempFiles.write(MarkdownExport.journal([e]), name: "pothos-eintrag-\(e.day.string).md")).map { ShareFile(url: $0) }
                        }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
            .sheet(isPresented: $editing) { NavigationStack { JournalEditorView(entry: e) } }
            .sheet(item: $exportFile) { f in ActivityView(items: [f.url]) }
        }
    }
}

struct OnThisDayView: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        let memories = ReviewEngine.onThisDay(store: store)
        let groups = Dictionary(grouping: memories, by: \.offsetLabel)
        let order = memories.map(\.offsetLabel).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        List {
            if memories.isEmpty {
                EmptyHint(title: String(localized: "Noch keine Erinnerungen"), message: String(localized: "Hier erscheint, was du vor einem Monat, drei Monaten oder Jahren gedacht, geplant und erreicht hast."), symbol: "clock.arrow.2.circlepath")
            }
            ForEach(order, id: \.self) { label in
                Section(label) {
                    ForEach(groups[label] ?? []) { m in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(m.kind) · \(Formatters.date(m.day))").font(.caption).foregroundStyle(Theme.accent)
                            Text(m.title).font(.body.weight(.medium))
                            if !m.text.isBlank { Text(m.text).font(.subheadline).foregroundStyle(Theme.textSecondary).lineLimit(4) }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("An diesem Tag")
    }
}
