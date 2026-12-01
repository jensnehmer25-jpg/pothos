import SwiftUI
import Charts
import PhotosUI
import PothosKit

/// Hub of the "Bibliothek" tab: books, knowledge, statistics.
struct LibraryView: View {
    @State private var segment = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Bereich", selection: $segment) {
                    Text("Bücher").tag(0)
                    Text("Wissen").tag(1)
                    Text("Statistik").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                switch segment {
                case 0: BooksListView()
                case 1: KnowledgeListView()
                default: ReadingStatsView()
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Bibliothek")
        }
    }
}

struct BookCover: View {
    let book: Book
    var width: CGFloat = 50

    var body: some View {
        Group {
            if let image = MediaStore.image(book.coverFile) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [(book.pillars.first?.color ?? Theme.accent).opacity(0.55), Theme.surfaceRaised], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Text(String(book.title.first(where: { $0.isLetter || $0.isNumber }) ?? "·"))
                        .font(.system(size: width * 0.45, design: .serif).weight(.semibold))
                        .foregroundStyle(Theme.textPrimary.opacity(0.8))
                }
            }
        }
        .frame(width: width, height: width * 1.5)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.border, lineWidth: 0.5))
        .accessibilityHidden(true)
    }
}

struct BooksListView: View {
    @Environment(PothosStore.self) private var store
    @State private var adding = false
    @State private var query = ""

    var body: some View {
        let books = store.books.items.filter { query.isEmpty || TextSearch.matches(query, [$0.title, $0.author, $0.category]) }
        let order: [ReadingStatus] = [.reading, .next, .paused, .reread, .wishlist, .finished, .abandoned]
        List {
            if books.isEmpty {
                EmptyHint(title: String(localized: "Deine Bibliothek ist leer"), message: String(localized: "Füge Bücher hinzu oder übernimm die kuratierte Startbibliothek in den Einstellungen."), symbol: "books.vertical")
            }
            ForEach(order) { status in
                let group = books.filter { $0.status == status }.sorted { ($0.priority, $0.updatedAt) > ($1.priority, $1.updatedAt) }
                if !group.isEmpty {
                    Section("\(status.label) (\(group.count))") {
                        ForEach(group) { book in
                            NavigationLink { BookDetailView(bookID: book.id) } label: { BookRow(book: book) }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .searchable(text: $query, prompt: "Titel, Autor, Kategorie")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { adding = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Buch hinzufügen")
                    .accessibilityIdentifier("addBook")
            }
        }
        .sheet(isPresented: $adding) { AddBookView() }
    }
}

struct BookRow: View {
    let book: Book
    var body: some View {
        HStack(spacing: 12) {
            BookCover(book: book, width: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(book.title).font(.body.weight(.medium)).foregroundStyle(Theme.textPrimary).lineLimit(2)
                Text(book.author).font(.caption).foregroundStyle(Theme.textSecondary)
                if book.status == .reading {
                    ProgressBar(value: ReadingEngine.progress(book), tint: Pillar.aristotle.color, height: 4)
                }
            }
            Spacer(minLength: 0)
            if let rating = book.rating {
                Text(String(repeating: "★", count: rating)).font(.caption2).foregroundStyle(Theme.accent)
            }
        }
    }
}

// MARK: - Add / search / scan

struct AddBookView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [BookSearchResult] = []
    @State private var searching = false
    @State private var error: String?
    @State private var scanning = false
    @State private var manual = false
    @State private var prefill: Book?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { manual = true } label: { Label("Manuell eingeben", systemImage: "square.and.pencil") }
                        .accessibilityIdentifier("manualBookEntry")
                }
                if store.settings.bookSearchEnabled {
                    Section {
                        HStack {
                            TextField("Titel, Autor oder ISBN", text: $query)
                                .onSubmit { Task { await search() } }
                                .textInputAutocapitalization(.never)
                            if searching { ProgressView() }
                        }
                        Button { Task { await search() } } label: { Label("In Open Library suchen", systemImage: "magnifyingglass") }
                            .disabled(query.isBlank || searching)
                        if BarcodeScannerView.isAvailable {
                            Button { scanning = true } label: { Label("ISBN-Barcode scannen", systemImage: "barcode.viewfinder") }
                        }
                    } header: {
                        Text("Buchsuche (optional, online)")
                    } footer: {
                        Text("Übertragen wird nur dein Suchbegriff bzw. die ISBN – keine Lesegewohnheiten oder Notizen.")
                    }
                    if let error { Section { Text(error).foregroundStyle(Theme.caution) } }
                    if !results.isEmpty {
                        Section("Ergebnisse") {
                            ForEach(results) { r in
                                Button { Task { await adopt(r) } } label: { SearchResultRow(result: r) }
                            }
                        }
                    }
                }
            }
            .pothosBackground()
            .navigationTitle("Buch hinzufügen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } } }
            .sheet(isPresented: $scanning) {
                BarcodeScannerView { code in
                    scanning = false
                    query = code
                    Task { await search() }
                }
                .ignoresSafeArea()
            }
            .navigationDestination(isPresented: $manual) { BookEditorView(book: prefill, onSaved: { dismiss() }) }
        }
    }

    private func search() async {
        guard !query.isBlank else { return }
        searching = true
        error = nil
        defer { searching = false }
        do {
            results = try await BookSearchService.search(query.trimmed)
            if results.isEmpty { error = String(localized: "Keine Treffer. Du kannst das Buch manuell eingeben.") }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func adopt(_ r: BookSearchResult) async {
        var b = Book()
        b.title = r.title
        b.author = r.author
        b.year = r.year
        b.isbn = r.isbn ?? ""
        b.pageCount = r.pages
        b.language = r.language ?? ""
        b.coverURL = r.coverURL?.absoluteString
        if let url = r.coverURL, let data = await BookSearchService.downloadCover(url) {
            b.coverFile = try? MediaStore.saveImage(data, prefix: "cover")
        }
        prefill = b
        manual = true
    }
}

struct SearchResultRow: View {
    let result: BookSearchResult
    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: result.coverURL) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Theme.surfaceRaised
            }
            .frame(width: 36, height: 54)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            VStack(alignment: .leading, spacing: 2) {
                Text(result.title).foregroundStyle(Theme.textPrimary)
                Text(result.author).font(.caption).foregroundStyle(Theme.textSecondary)
                HStack(spacing: 6) {
                    if let y = result.year { Text(String(y)) }
                    if let p = result.pages { Text(result.pagesApproximate ? "≈ \(p) S." : "\(p) S.") }
                    if let i = result.isbn { Text("ISBN \(i)") }
                }
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

// MARK: - Editor

struct BookEditorView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Book
    @State private var photo: PhotosPickerItem?
    var onSaved: (() -> Void)?

    init(book: Book?, onSaved: (() -> Void)? = nil) {
        _draft = State(initialValue: book ?? Book())
        self.onSaved = onSaved
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    BookCover(book: draft, width: 64)
                    VStack(alignment: .leading) {
                        PhotosPicker(selection: $photo, matching: .images) { Label("Cover wählen", systemImage: "photo") }
                        if draft.coverFile != nil {
                            Button("Cover entfernen", role: .destructive) { MediaStore.delete(draft.coverFile); draft.coverFile = nil }.font(.caption)
                        }
                    }
                }
            }
            Section("Buch") {
                TextField("Titel", text: $draft.title, axis: .vertical).accessibilityIdentifier("bookTitle")
                TextField("Autor", text: $draft.author)
                Picker("Format", selection: $draft.format) { ForEach(BookFormat.allCases) { Text($0.label).tag($0) } }
                Picker("Lesestatus", selection: $draft.status) { ForEach(ReadingStatus.allCases) { Text($0.label).tag($0) } }
                ScalePicker(title: String(localized: "Priorität"), value: $draft.priority)
            }
            Section("Metadaten") {
                TextField("ISBN", text: $draft.isbn).keyboardType(.numbersAndPunctuation)
                IntField(title: String(localized: "Erscheinungsjahr"), value: $draft.year)
                TextField("Kategorie", text: $draft.category)
                TextField("Sprache", text: $draft.language)
                if draft.format == .audiobook {
                    IntField(title: String(localized: "Gesamtdauer"), value: $draft.audioMinutesTotal, unit: String(localized: "Min."))
                    IntField(title: String(localized: "Aktuelle Position"), value: Binding(get: { draft.audioMinutesCurrent }, set: { draft.audioMinutesCurrent = $0 ?? 0 }), unit: String(localized: "Min."))
                } else {
                    IntField(title: String(localized: "Seitenanzahl"), value: $draft.pageCount)
                    IntField(title: String(localized: "Aktuelle Seite"), value: Binding(get: { draft.currentPage }, set: { draft.currentPage = $0 ?? 0 }))
                }
                if (draft.format == .audiobook ? draft.audioMinutesTotal : draft.pageCount) == nil {
                    VStack(alignment: .leading) {
                        Text("Fortschritt (manuell): \(NumberText.percent(draft.manualProgress ?? 0))")
                        Slider(value: Binding(get: { draft.manualProgress ?? 0 }, set: { draft.manualProgress = $0 }), in: 0...1, step: 0.05)
                    }
                }
            }
            Section("Zeitraum") {
                OptionalDayField(title: String(localized: "Begonnen am"), day: $draft.startDay)
                OptionalDayField(title: String(localized: "Abgeschlossen am"), day: $draft.finishDay)
                OptionalDayField(title: String(localized: "Geplante Wiederholung"), day: $draft.rereadDay)
            }
            Section("Einordnung") {
                PillarSelector(selection: $draft.pillars)
                RatingRow(title: String(localized: "Persönliche Bewertung"), value: $draft.rating, range: 1...5)
                MultiPickerLink(title: String(localized: "Charaktereigenschaften"), items: Picks.traits(store), selection: $draft.traitIDs)
                MultiPickerLink(title: String(localized: "Langfristige Ziele"), items: Picks.goals(store), selection: $draft.goalIDs)
            }
            Section("Kritische Einordnung") {
                LongTextField(title: String(localized: "Wie ordne ich die Inhalte ein?"), text: $draft.criticalNote)
            }
        }
        .pothosBackground()
        .navigationTitle(draft.title.isEmpty ? String(localized: "Neues Buch") : draft.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    draft.title = draft.title.trimmed
                    store.saveBook(draft)
                    if let onSaved { onSaved() } else { dismiss() }
                }
                .disabled(draft.title.isBlank)
                .accessibilityIdentifier("saveBook")
            }
        }
        .onChange(of: photo) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let name = try? MediaStore.saveImage(data, prefix: "cover") {
                    MediaStore.delete(draft.coverFile)
                    draft.coverFile = name
                }
            }
        }
    }
}

// MARK: - Detail

struct BookDetailView: View {
    let bookID: UUID
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var logging = false
    @State private var reflecting = false
    @State private var addingNote = false
    @State private var confirmDelete = false

    var body: some View {
        if let book = store.books.item(bookID) {
            detail(book)
        } else {
            EmptyHint(title: String(localized: "Buch nicht gefunden"), message: "", symbol: "book")
        }
    }

    @ViewBuilder
    private func detail(_ book: Book) -> some View {
        let today = store.today
        let sessions = store.sessions(for: book.id)
        let notes = store.notes(for: book.id)
        let projected = ReadingEngine.projectedFinish(book, sessions: sessions, today: today)
        List {
            Section {
                HStack(alignment: .top, spacing: 16) {
                    BookCover(book: book, width: 90)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(book.title).font(.pothosTitle3)
                        Text(book.author).foregroundStyle(Theme.textSecondary)
                        Label(book.status.label, systemImage: book.status.symbol).font(.caption)
                        HStack { ForEach(book.pillars) { PillarBadge(pillar: $0, compact: true) } }
                    }
                }
                .listRowBackground(Color.clear)
                VStack(alignment: .leading, spacing: 6) {
                    ProgressBar(value: ReadingEngine.progress(book), tint: Pillar.aristotle.color)
                    HStack {
                        Text(ReadingEngine.positionText(book))
                        Spacer()
                        if let projected { Text("Voraussichtlich fertig: \(Formatters.date(projected))") }
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                }
                HStack {
                    Button { logging = true } label: { Label("Lesesession", systemImage: "timer") }.buttonStyle(.borderedProminent)
                    if book.status != .finished {
                        Button { store.finishBook(book); reflecting = true } label: { Label("Abschließen", systemImage: "checkmark.seal") }.buttonStyle(.bordered)
                    } else {
                        Button { reflecting = true } label: { Label("Reflexion", systemImage: "lightbulb") }.buttonStyle(.bordered)
                    }
                }
            }
            if !book.criticalNote.isBlank {
                Section("Kritische Einordnung") {
                    Text(book.criticalNote).font(.subheadline).foregroundStyle(Theme.textSecondary)
                }
            }
            Section {
                ForEach(notes) { n in
                    BookNoteRow(note: n)
                        .swipeActions { Button(role: .destructive) { store.delete(n, label: String(n.text.prefix(30))) } label: { Label("Löschen", systemImage: "trash") } }
                }
                Button { addingNote = true } label: { Label("Notiz, Zitat oder Erkenntnis", systemImage: "plus") }
            } header: {
                Text("Notizen & Zitate (\(notes.count))")
            } footer: {
                Text("Zitate bitte mit Seitenangabe aus deiner Ausgabe erfassen.")
            }
            Section("Zusammenfassung & Umsetzung") {
                BookTextField(book: book, title: String(localized: "Persönliche Zusammenfassung"), keyPath: \.summary)
                BookTextField(book: book, title: String(localized: "Erkenntnisse"), keyPath: \.insights)
                BookTextField(book: book, title: String(localized: "Konkrete Umsetzungsschritte"), keyPath: \.actionSteps)
                BookTextField(book: book, title: String(localized: "Notizen"), keyPath: \.notes)
            }
            if let reflection = book.reflection {
                Section("Reflexion nach dem Lesen") {
                    AnswerList(questions: QuestionCatalog.bookReflection, answers: reflection.answers)
                }
            }
            if !sessions.isEmpty {
                Section("Lesesessions (\(sessions.count) · \(Formatters.minutes(sessions.reduce(0) { $0 + $1.minutes })))") {
                    ForEach(sessions.reversed()) { s in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(Formatters.date(s.day))
                                Spacer()
                                Text(book.format == .audiobook ? Formatters.minutes(s.minutes) : "\(s.pagesRead) S. · \(Formatters.minutes(s.minutes))").foregroundStyle(Theme.textSecondary)
                            }
                            if !s.insight.isBlank { Text(s.insight).font(.caption).foregroundStyle(Theme.textSecondary) }
                        }
                        .font(.subheadline)
                        .swipeActions { Button(role: .destructive) { store.delete(s, label: "") } label: { Label("Löschen", systemImage: "trash") } }
                    }
                }
            }
            Section("Details") {
                if !book.isbn.isEmpty { LabeledContent("ISBN", value: book.isbn) }
                if let y = book.year { LabeledContent("Jahr", value: String(y)) }
                if !book.category.isEmpty { LabeledContent("Kategorie", value: book.category) }
                if let s = book.startDay { LabeledContent("Begonnen", value: Formatters.date(s)) }
                if let f = book.finishDay { LabeledContent("Abgeschlossen", value: Formatters.date(f)) }
                if let r = book.rereadDay { LabeledContent("Wiederholung geplant", value: Formatters.date(r)) }
                ForEach(book.goalIDs.compactMap { store.goals.item($0) }) { g in Label(g.title, systemImage: "target") }
                ForEach(book.traitIDs.compactMap { store.traits.item($0) }) { t in Label(t.name, systemImage: "person.crop.circle") }
            }
            Section { Button("Buch löschen", role: .destructive) { confirmDelete = true } }
        }
        .pothosBackground()
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Bearbeiten") { editing = true } } }
        .sheet(isPresented: $editing) { NavigationStack { BookEditorView(book: book) } }
        .sheet(isPresented: $logging) { ReadingSessionSheet(book: book) }
        .sheet(isPresented: $reflecting) { NavigationStack { BookReflectionView(bookID: book.id) } }
        .sheet(isPresented: $addingNote) { NavigationStack { BookNoteEditor(bookID: book.id) } }
        .confirmationDialog("Buch inklusive Notizen und Sessions löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { store.deleteBook(book); dismiss() }
        }
    }
}

struct BookTextField: View {
    let book: Book
    let title: String
    let keyPath: WritableKeyPath<Book, String>
    @Environment(PothosStore.self) private var store
    @State private var text = ""
    @State private var loaded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.medium)).foregroundStyle(Theme.textSecondary)
            TextField(title, text: $text, axis: .vertical)
                .onSubmit(save)
        }
        .onAppear { if !loaded { text = book[keyPath: keyPath]; loaded = true } }
        .onDisappear(perform: save)
    }

    private func save() {
        guard var b = store.books.item(book.id), b[keyPath: keyPath] != text else { return }
        b[keyPath: keyPath] = text
        store.saveBook(b)
    }
}

struct BookNoteRow: View {
    let note: BookNote
    @Environment(PothosStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(note.kind.label, systemImage: note.kind.symbol).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                Spacer()
                if let p = note.page { Text("S. \(p)").font(.caption).foregroundStyle(Theme.textSecondary) }
            }
            Text(note.text).font(note.kind == .quote ? .pothosQuote : .subheadline)
            if note.knowledgeID == nil {
                Button("In Wissensdatenbank übernehmen") {
                    var k = KnowledgeEntry()
                    k.kind = note.kind == .quote ? .quote : .idea
                    k.title = String(note.text.prefix(60))
                    k.body = note.text
                    k.bookID = note.bookID
                    if let book = store.books.item(note.bookID) {
                        k.source = book.author + " – " + book.title + (note.page.map { ", S. \($0)" } ?? "")
                    }
                    store.saveKnowledge(k)
                    var n = note
                    n.knowledgeID = k.id
                    store.save(n)
                }
                .font(.caption)
            }
        }
    }
}

struct BookNoteEditor: View {
    let bookID: UUID
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var note = BookNote()

    var body: some View {
        Form {
            Picker("Art", selection: $note.kind) { ForEach(BookNoteKind.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) } }
            LongTextField(title: String(localized: "Text"), text: $note.text, minLines: 4)
            IntField(title: String(localized: "Seite / Minute"), value: $note.page)
        }
        .pothosBackground()
        .navigationTitle("Notiz")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") { note.bookID = bookID; store.save(note); dismiss() }.disabled(note.text.isBlank)
            }
        }
    }
}

// MARK: - Reading session with timer

struct ReadingSessionSheet: View {
    let book: Book
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var session = ReadingSession()
    @State private var pages: Int?
    @State private var endPosition: Int?
    @State private var minutes: Int?
    @State private var timerStart: Date?
    @State private var accumulated: TimeInterval = 0
    @State private var finishPrompt = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Timer") {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let elapsed = accumulated + (timerStart.map { context.date.timeIntervalSince($0) } ?? 0)
                        HStack {
                            Text(Duration.seconds(Int(elapsed)).formatted(.time(pattern: .hourMinuteSecond)))
                                .font(.system(.largeTitle, design: .serif).monospacedDigit())
                            Spacer()
                            Button(timerStart == nil ? "Start" : "Stopp") { toggleTimer() }
                                .buttonStyle(.borderedProminent)
                        }
                    }
                }
                Section("Fortschritt") {
                    DayField(title: String(localized: "Datum"), day: $session.day)
                    if book.format == .audiobook {
                        IntField(title: String(localized: "Position danach"), value: $endPosition, unit: String(localized: "Min."))
                    } else {
                        IntField(title: String(localized: "Gelesene Seiten"), value: $pages)
                        IntField(title: String(localized: "oder: Aktuelle Seite"), value: $endPosition)
                        Text("Bisher: \(ReadingEngine.positionText(book))").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                    IntField(title: String(localized: "Lesedauer"), value: $minutes, unit: String(localized: "Min."))
                }
                Section("Reflexion") {
                    TextField("Wichtigste Erkenntnis der Session", text: $session.insight, axis: .vertical)
                    TextField("Persönliche Notiz", text: $session.note, axis: .vertical)
                }
            }
            .pothosBackground()
            .navigationTitle(book.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Sichern", action: save).disabled(!canSave) }
            }
            .alert("Ende des Buches erreicht", isPresented: $finishPrompt) {
                Button("Abschließen & reflektieren") {
                    if let b = store.books.item(book.id) { store.finishBook(b) }
                    dismiss()
                }
                Button("Später", role: .cancel) { dismiss() }
            } message: {
                Text("Möchtest du das Buch als abgeschlossen markieren?")
            }
        }
    }

    private var canSave: Bool { (pages ?? 0) > 0 || endPosition != nil || (minutes ?? 0) > 0 || timerStart != nil || accumulated > 0 }

    private func toggleTimer() {
        if let start = timerStart {
            accumulated += Date().timeIntervalSince(start)
            timerStart = nil
            minutes = max(minutes ?? 0, Int((accumulated / 60).rounded()))
        } else {
            timerStart = Date()
        }
    }

    private func save() {
        if timerStart != nil { toggleTimer() }
        session.bookID = book.id
        session.pagesRead = max(0, pages ?? 0)
        session.endPosition = endPosition
        session.minutes = max(0, minutes ?? Int((accumulated / 60).rounded()))
        if book.format == .audiobook && endPosition == nil { session.endPosition = nil }
        let result = store.addReadingSession(session)
        if let habit = store.habits.items.first(where: { $0.templateKey == "reading" && !$0.isArchived }), session.minutes > 0 {
            let existing = store.habitLog(habitID: habit.id, day: session.day)?.value ?? 0
            store.setHabitValue(habit, day: session.day, value: existing + Double(session.minutes))
        }
        if result.reachedEnd { finishPrompt = true } else { dismiss() }
    }
}

// MARK: - Knowledge to action

struct BookReflectionView: View {
    let bookID: UUID
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var answers: [String: String] = [:]
    @State private var createGoal = false
    @State private var createHabit = false
    @State private var createdTask = false

    var body: some View {
        let book = store.books.item(bookID)
        Form {
            Section {
                Text("Wissen → Reflexion → Handlung → Erfahrung → Charakterentwicklung").font(.footnote).foregroundStyle(Theme.accent)
            }
            QuestionFields(questions: QuestionCatalog.bookReflection, answers: $answers)
            Section {
                Button { createGoal = true } label: { Label("Ziel aus der Handlung erstellen", systemImage: "target") }
                Button { createHabit = true } label: { Label("Gewohnheit daraus ableiten", systemImage: "checklist") }
                Button {
                    var item = ActionItem()
                    item.title = (answers["action"] ?? "").trimmed.nilIfBlank ?? String(localized: "Umsetzung: \(book?.title ?? "")")
                    item.bookID = bookID
                    item.dueDay = store.today.adding(days: 7)
                    store.save(item)
                    createdTask = true
                } label: { Label("Als Aufgabe übernehmen", systemImage: "checkmark.square") }
            } header: {
                Text("Handlung ableiten")
            }
        }
        .pothosBackground()
        .navigationTitle(book?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Schließen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Sichern") {
                    guard var b = store.books.item(bookID) else { return }
                    var r = b.reflection ?? BookReflection()
                    r.answers = answers
                    r.date = Date()
                    b.reflection = r
                    store.saveBook(b)
                    dismiss()
                }
            }
        }
        .sensoryFeedback(.success, trigger: createdTask)
        .onAppear { answers = book?.reflection?.answers ?? [:] }
        .sheet(isPresented: $createGoal) {
            NavigationStack { GoalEditorView(goal: nil, title: answers["action"] ?? "", motivation: String(localized: "Abgeleitet aus „\(book?.title ?? "")“")) }
        }
        .sheet(isPresented: $createHabit) {
            NavigationStack { HabitEditorView(habit: { var h = Habit(); h.name = (answers["action"] ?? "").trimmed; h.pillar = book?.pillars.first ?? .aristotle; return h }()) }
        }
    }
}

// MARK: - Stats

struct ReadingStatsView: View {
    @Environment(PothosStore.self) private var store
    @State private var range: AnalyticsRange = .year

    var body: some View {
        let today = store.today
        let r = range.range(today: today, earliest: store.readingSessions.items.map(\.day).min(), firstWeekday: store.settings.firstWeekday)
        let stats = ReadingEngine.stats(books: store.books.items, sessions: store.readingSessions.items, range: r, today: today)
        let goal = ReadingEngine.yearGoal(books: store.books.items, year: today.year, goal: store.settings.readingGoalPerYear, today: today)
        let minutes = AnalyticsEngine.readingMinutesSeries(store, range: r)
        List {
            Section {
                Picker("Zeitraum", selection: $range) {
                    ForEach(AnalyticsRange.presets) { Text($0.label).tag($0) }
                }
            }
            Section("Jahresleseziel \(String(today.year))") {
                HStack(spacing: 16) {
                    ProgressRing(value: goal.goal > 0 ? Double(goal.finished) / Double(goal.goal) : 0, lineWidth: 8, label: "\(goal.finished)/\(goal.goal)")
                        .frame(width: 76, height: 76)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Erwartet bis heute: \(NumberText.format(goal.expected, maxFraction: 1))").font(.subheadline)
                        Text(Double(goal.finished) >= goal.expected ? "Du liegst im Plan." : "Kein Grund zur Eile – Lesen ist kein Wettrennen.")
                            .font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    StatTile(title: String(localized: "Bücher"), value: "\(stats.booksFinished)")
                    StatTile(title: String(localized: "Seiten"), value: "\(stats.pagesRead)")
                    StatTile(title: String(localized: "Lesezeit"), value: Formatters.minutes(stats.minutesRead))
                    StatTile(title: String(localized: "Ø pro Tag"), value: "\(NumberText.format(stats.averageDailyMinutes, maxFraction: 1)) Min.")
                    StatTile(title: String(localized: "Lesetage"), value: "\(stats.readingDays)")
                    StatTile(title: String(localized: "Ø Seiten/Buch"), value: stats.averagePagesPerBook.map { NumberText.format($0, maxFraction: 0) } ?? "–")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section("Lesezeit") {
                Chart(minutes) { p in
                    BarMark(x: .value("Zeitraum", p.day.noon()), y: .value("Minuten", p.value))
                        .foregroundStyle(Pillar.aristotle.color.gradient)
                }
                .frame(height: 160)
            }
            Section("Abgeschlossene Bücher pro Monat") {
                Chart(stats.finishedPerMonth.map { ChartPoint(day: $0.month, value: Double($0.count)) }) { item in
                    BarMark(x: .value("Monat", item.day.noon(), unit: .month), y: .value("Bücher", item.value))
                        .foregroundStyle(Theme.accent.gradient)
                }
                .frame(height: 140)
            }
        }
        .pothosBackground()
    }
}
