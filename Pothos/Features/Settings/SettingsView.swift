import SwiftUI
import UniformTypeIdentifiers
import UserNotifications
import PothosKit

struct SettingsView: View {
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let settings = store.settings
        NavigationStack {
            List {
                Section {
                    NavigationLink { ProfileSettingsView() } label: { HubRow(title: String(localized: "Profil"), subtitle: store.profile.name.isEmpty ? String(localized: "Name, Geburtsdatum, Position") : store.profile.name, symbol: "person.crop.circle") }
                    NavigationLink { NotificationSettingsView() } label: { HubRow(title: String(localized: "Erinnerungen"), subtitle: String(localized: "Rituale, Reviews, Fristen"), symbol: "bell") }
                    NavigationLink { PrivacySettingsView() } label: { HubRow(title: String(localized: "Datenschutz & Sperre"), subtitle: String(localized: "Face ID, App-Switcher, Finanzen"), symbol: "lock.shield") }
                    NavigationLink { DataSettingsView() } label: { HubRow(title: String(localized: "Daten, Backup & Export"), subtitle: settings.lastBackupAt.map { String(localized: "Letztes Backup: \(Formatters.dateTime($0))") } ?? String(localized: "Noch kein manuelles Backup"), symbol: "externaldrive") }
                        .accessibilityIdentifier("dataSettingsLink")
                }
                Section("Darstellung") {
                    Picker("Erscheinungsbild", selection: binding(\.appearance)) {
                        ForEach(Appearance.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("Sprache der Inhalte", selection: binding(\.language)) {
                        ForEach(AppLanguage.allCases) { Text($0.displayName).tag($0) }
                    }
                    Button("Sprache der Oberfläche (iOS-Einstellungen)") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    Picker("Woche beginnt am", selection: binding(\.firstWeekday)) {
                        Text("Montag").tag(1)
                        Text("Sonntag").tag(7)
                    }
                }
                Section("Dashboard") {
                    Toggle("Manifest anzeigen", isOn: binding(\.showManifestoOnDashboard))
                    Toggle("Philosophischer Impuls", isOn: binding(\.showImpulse))
                    Picker("Standard-Check-in", selection: binding(\.defaultCheckInMode)) {
                        ForEach(CheckInMode.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("Herausforderungen", selection: binding(\.challengeFrequency)) {
                        ForEach(ChallengeFrequency.allCases) { Text($0.label).tag($0) }
                    }
                    Toggle("Persönlicher Mentor", isOn: binding(\.mentorEnabled))
                }
                Section("Lesen") {
                    Stepper("Jahresleseziel: \(settings.readingGoalPerYear) Bücher", value: binding(\.readingGoalPerYear), in: 1...200)
                    Stepper("Tägliche Lesezeit: \(settings.dailyReadingMinutes) Min.", value: binding(\.dailyReadingMinutes), in: 0...240, step: 5)
                    Toggle("Online-Buchsuche (Open Library)", isOn: binding(\.bookSearchEnabled))
                }
                Section {
                    Toggle("Activity Index anzeigen", isOn: binding(\.activityIndexEnabled))
                    if settings.activityIndexEnabled {
                        weightStepper(String(localized: "Gewohnheiten"), \.habits)
                        weightStepper(String(localized: "Strategische Ziele"), \.goals)
                        weightStepper(String(localized: "Bildung"), \.education)
                        weightStepper(String(localized: "Reflexion"), \.reflection)
                        weightStepper(String(localized: "Charakterübungen"), \.character)
                    }
                    NavigationLink("Priorisierung von Zielen") { PrioritizationView() }
                } header: {
                    Text("Analytik")
                } footer: {
                    Text("Der Index misst ausschließlich dokumentierte Aktivitäten – nicht deinen Wert oder deine Persönlichkeit.")
                }
                Section {
                    Toggle("Apple Health (optional)", isOn: binding(\.healthKitEnabled))
                } footer: {
                    Text("Erfordert die HealthKit-Capability (siehe CAPABILITIES.md). Daten werden nur gelesen, nachdem du zugestimmt hast.")
                }
                Section("Vorlagen") {
                    Button("Startgewohnheiten ergänzen") { Seeder.seedHabits(store, language: settings.language) }
                    Button("Kuratierte Startbibliothek ergänzen") { Seeder.seedBooks(store, language: settings.language) }
                    Button(store.profile.onboardingStep > 0 ? "Onboarding fortsetzen" : "Onboarding erneut durchlaufen") {
                        store.updateProfile { $0.onboardingCompleted = false }
                        dismiss()
                    }
                }
                Section {
                    LabeledContent("Version", value: BackupService.appVersion)
                    Text("PÓTHOS – The Art of Becoming\nDream with ambition. Think with reason. Act with determination. Master yourself.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                    Text("Lokal, offline, ohne Konto, ohne Tracking. Details in PRIVACY.md.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .pothosBackground()
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
    }

    private func binding<V>(_ keyPath: WritableKeyPath<AppSettings, V>) -> Binding<V> {
        Binding(get: { store.settings[keyPath: keyPath] }, set: { v in store.updateSettings { $0[keyPath: keyPath] = v } })
    }

    private func weightStepper(_ title: String, _ key: WritableKeyPath<ActivityWeights, Double>) -> some View {
        let value = store.settings.activityWeights[keyPath: key]
        return Stepper("\(title): \(Int(value)) %", value: Binding(get: { value }, set: { v in store.updateSettings { $0.activityWeights[keyPath: key] = v } }), in: 0...100, step: 5)
    }
}

struct ProfileSettingsView: View {
    @Environment(PothosStore.self) private var store
    @State private var profile = UserProfile()
    @State private var loaded = false

    var body: some View {
        Form {
            Section("Person") {
                TextField("Name", text: $profile.name)
                OptionalDayField(title: String(localized: "Geburtsdatum"), day: $profile.birthDate, defaultDay: LocalDay(year: 1994, month: 1, day: 1))
            }
            Section("Beruf") {
                TextField("Aktuelle Position", text: $profile.currentPosition)
                TextField("Organisation", text: $profile.organization)
                TextField("Berufliche Ausrichtung", text: $profile.careerAspiration)
            }
            Section("Leitmotiv") {
                LongTextField(title: String(localized: "Persönliches Leitmotiv"), text: $profile.motto)
                Button("Standard-Leitmotiv einsetzen") { profile.motto = SeedCatalog.motto.text }
            }
            Section("Interessen") { TagEditor(tags: $profile.interests) }
            Section("Kontext") { LongTextField(title: String(localized: "Persönlicher Kontext"), text: $profile.context, minLines: 4) }
        }
        .pothosBackground()
        .navigationTitle("Profil")
        .onAppear { if !loaded { profile = store.profile; loaded = true } }
        .onDisappear { if loaded && profile != store.profile { store.save(profile) } }
    }
}

struct NotificationSettingsView: View {
    @Environment(PothosStore.self) private var store
    @Environment(NotificationService.self) private var notifications
    @State private var pending: [UNNotificationRequest] = []

    var body: some View {
        List {
            Section {
                switch notifications.status {
                case .authorized, .provisional, .ephemeral:
                    Label("Benachrichtigungen erlaubt", systemImage: "checkmark.circle").foregroundStyle(Theme.positive)
                case .denied:
                    Label("In iOS deaktiviert", systemImage: "bell.slash").foregroundStyle(Theme.caution)
                    Button("iOS-Einstellungen öffnen") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                default:
                    Text("PÓTHOS erinnert dich lokal an deine Rituale und Reviews – ohne Server, ohne Tracking.").font(.footnote)
                    Button("Benachrichtigungen erlauben") { Task { await notifications.requestAuthorization(); await notifications.reschedule(store: store) } }
                }
                Button("Testbenachrichtigung senden (in 5 Sek.)") { Task { await notifications.sendTest() } }
                LabeledContent("Geplante Benachrichtigungen", value: "\(notifications.pendingCount)")
            } footer: {
                Text("Fokus-Modi und iOS-Einstellungen können die Zustellung beeinflussen. iOS erlaubt höchstens 64 geplante Benachrichtigungen; PÓTHOS plant die nächsten Termine automatisch neu.")
            }
            ForEach(NotificationKind.allCases) { kind in
                NotificationRow(kind: kind)
            }
            Section("Eigene Erinnerungen") {
                NavigationLink("Erinnerungen verwalten (\(store.reminders.items.count))") { RemindersView() }
            }
            if !pending.isEmpty {
                Section("Aktuell geplant") {
                    ForEach(pending, id: \.identifier) { r in
                        VStack(alignment: .leading) {
                            Text(r.content.title).font(.subheadline)
                            if let t = r.trigger as? UNCalendarNotificationTrigger, let next = t.nextTriggerDate() {
                                Text(Formatters.dateTime(next)).font(.caption).foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Erinnerungen")
        .task {
            await notifications.reschedule(store: store)
            pending = await notifications.pendingRequests()
        }
    }
}

struct NotificationRow: View {
    let kind: NotificationKind
    @Environment(PothosStore.self) private var store

    var body: some View {
        let setting = store.settings.notification(kind)
        Section {
            Toggle(kind.label, isOn: Binding(get: { setting.enabled }, set: { v in update { $0.enabled = v } }))
            if setting.enabled {
                TimeField(title: String(localized: "Uhrzeit"),
                          hour: Binding(get: { setting.hour }, set: { h in update { $0.hour = h } }),
                          minute: Binding(get: { setting.minute }, set: { m in update { $0.minute = m } }))
                if kind.hasWeekday {
                    Picker("Wochentag", selection: Binding(get: { setting.weekday ?? 7 }, set: { w in update { $0.weekday = w } })) {
                        ForEach(1...7, id: \.self) { iso in
                            Text(Calendar.current.weekdaySymbols[iso % 7]).tag(iso)
                        }
                    }
                }
                if kind.hasLeadTime {
                    Stepper("Vorlauf: \(setting.daysBefore ?? 3) Tage", value: Binding(get: { setting.daysBefore ?? 3 }, set: { d in update { $0.daysBefore = d } }), in: 0...30)
                }
            }
        } footer: {
            Text(footer)
        }
    }

    private var footer: String {
        switch kind {
        case .monthlyReview: return String(localized: "Am letzten Tag des Monats.")
        case .quarterlyReview: return String(localized: "Am letzten Tag des Quartals.")
        case .annualReview: return String(localized: "Am 31. Dezember.")
        case .goalDeadline: return String(localized: "Vor dem Zieldatum eines Ziels und am Fälligkeitstag von Meilensteinen.")
        case .decisionReview: return String(localized: "Am Review-Datum einer Entscheidung.")
        case .knowledgeReview: return String(localized: "Wenn Erkenntnisse zur Wiederholung fällig sind.")
        default: return ""
        }
    }

    private func update(_ mutate: (inout NotificationSetting) -> Void) {
        var s = store.settings.notification(kind)
        mutate(&s)
        store.updateSettings { $0.setNotification(kind, s) }
    }
}

struct RemindersView: View {
    @Environment(PothosStore.self) private var store
    @State private var editing: Reminder?

    var body: some View {
        List {
            Button { editing = Reminder() } label: { Label("Erinnerung hinzufügen", systemImage: "plus") }
            ForEach(store.reminders.items.sorted { $0.title < $1.title }) { r in
                Button { editing = r } label: {
                    VStack(alignment: .leading) {
                        Text(r.title).foregroundStyle(r.isEnabled ? Theme.textPrimary : Theme.textSecondary)
                        Text("\(r.repeatRule.label) · \(LocalDay.pad(r.hour, 2)):\(LocalDay.pad(r.minute, 2))").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
                .swipeActions { Button(role: .destructive) { store.delete(r, label: r.title) } label: { Label("Löschen", systemImage: "trash") } }
            }
        }
        .pothosBackground()
        .navigationTitle("Eigene Erinnerungen")
        .sheet(item: $editing) { r in NavigationStack { ReminderEditor(reminder: r) } }
    }
}

struct ReminderEditor: View {
    @State var reminder: Reminder
    @Environment(PothosStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Titel", text: $reminder.title)
            TextField("Text", text: $reminder.body, axis: .vertical)
            Picker("Wiederholung", selection: $reminder.repeatRule) { ForEach(ReminderRepeat.allCases) { Text($0.label).tag($0) } }
            DayField(title: reminder.repeatRule == .once ? String(localized: "Datum") : String(localized: "Ab (bestimmt Wochentag / Tag im Monat)"), day: $reminder.day)
            TimeField(title: String(localized: "Uhrzeit"), hour: $reminder.hour, minute: $reminder.minute)
            Toggle("Aktiv", isOn: $reminder.isEnabled)
        }
        .pothosBackground()
        .navigationTitle("Erinnerung")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Sichern") { store.save(reminder); dismiss() }.disabled(reminder.title.isBlank) }
        }
    }
}

struct PrivacySettingsView: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppLockManager.self) private var lock

    var body: some View {
        let settings = store.settings
        Form {
            Section {
                Toggle("App mit \(lock.biometryLabel) sperren", isOn: Binding(get: { settings.appLockEnabled }, set: { v in
                    if v {
                        Task { if await lock.verifyForEnabling() { store.updateSettings { $0.appLockEnabled = true } } }
                    } else {
                        store.updateSettings { $0.appLockEnabled = false }
                    }
                }))
                .disabled(!lock.canAuthenticate)
                if settings.appLockEnabled {
                    Picker("Automatisch sperren nach", selection: Binding(get: { settings.autoLockMinutes }, set: { v in store.updateSettings { $0.autoLockMinutes = v } })) {
                        Text("Sofort").tag(0)
                        Text("1 Minute").tag(1)
                        Text("5 Minuten").tag(5)
                        Text("15 Minuten").tag(15)
                        Text("1 Stunde").tag(60)
                    }
                }
                Toggle("Finanzdaten zusätzlich schützen", isOn: Binding(get: { settings.financeLockEnabled }, set: { v in store.updateSettings { $0.financeLockEnabled = v } }))
                Toggle("Sichtschutz im App-Switcher", isOn: Binding(get: { settings.privacyShieldEnabled }, set: { v in store.updateSettings { $0.privacyShieldEnabled = v } }))
                if let error = lock.lastError { Text(error).font(.caption).foregroundStyle(Theme.caution) }
            } footer: {
                Text("Die Sperre schützt die Oberfläche. Gespeicherte Daten sind durch die iOS-Datenverschlüsselung geschützt (Gerätecode erforderlich) – eine zusätzliche App-eigene Verschlüsselung findet nicht statt.")
            }
            Section("Grundsätze") {
                Label("Alle Daten bleiben lokal auf deinem iPhone", systemImage: "iphone")
                Label("Kein Konto, keine Werbung, kein Tracking", systemImage: "eye.slash")
                Label("Netzwerk nur für die optionale Buchsuche", systemImage: "network")
                Label("Keine Übertragung von Journal- oder Finanzdaten", systemImage: "lock")
            }
            .font(.subheadline)
        }
        .pothosBackground()
        .navigationTitle("Datenschutz")
    }
}

struct DataSettingsView: View {
    @Environment(PothosStore.self) private var store
    @State private var shareFile: ShareFile?
    @State private var importing = false
    @State private var inspection: BackupService.Inspection?
    @State private var message: String?
    @State private var confirmDeleteAll = false
    @State private var deleteConfirmText = ""
    @State private var restoreURL: URL?

    var body: some View {
        let settings = store.settings
        List {
            Section {
                Button { run { shareFile = ShareFile(url: try BackupService.makeShareableBackup(store: store)) } } label: {
                    Label("Vollständiges Backup exportieren (JSON)", systemImage: "square.and.arrow.up")
                }
                .accessibilityIdentifier("exportBackup")
                Button { importing = true } label: { Label("Backup importieren …", systemImage: "square.and.arrow.down") }
                Toggle("Automatisches lokales Backup (täglich)", isOn: Binding(get: { settings.autoBackupEnabled }, set: { v in store.updateSettings { $0.autoBackupEnabled = v } }))
                NavigationLink("Lokale Backups (\(BackupService.localBackups().count))") { LocalBackupsView() }
            } header: {
                Text("Backup & Wiederherstellung")
            } footer: {
                Text("Exportiere regelmäßig ein Backup in die Dateien-App oder iCloud Drive – besonders vor App-Updates. Vor jedem Import wird automatisch eine Sicherung erstellt.")
            }
            Section("Tabellen (CSV)") {
                ForEach(CSVExport.allCases) { export in
                    Button(export.title) { run { shareFile = ShareFile(url: try TempFiles.write(export.make(store: store), name: export.fileName)) } }
                }
            }
            Section("Texte (Markdown)") {
                Button("Journal") { run { shareFile = ShareFile(url: try TempFiles.write(MarkdownExport.journal(store.journal.items), name: "pothos-journal.md")) } }
                Button("Wissensdatenbank") { run { shareFile = ShareFile(url: try TempFiles.write(MarkdownExport.knowledge(store.knowledge.items, bookTitle: { store.books.item($0)?.title }), name: "pothos-wissen.md")) } }
                Button("Erfolgsjournal") { run { shareFile = ShareFile(url: try TempFiles.write(MarkdownExport.achievements(store.achievements.items), name: "pothos-erfolge.md")) } }
            }
            Section {
                Button("Beispieldaten importieren") { Seeder.importSampleData(store, language: settings.language); message = String(localized: "Beispieldaten wurden hinzugefügt. Sie sind mit [Beispiel] markiert und können jederzeit entfernt werden.") }
                if !settings.sampleRecordIDs.isEmpty {
                    Button("Beispieldaten entfernen (\(settings.sampleRecordIDs.count))", role: .destructive) { store.removeSampleData() }
                }
            } header: {
                Text("Beispieldaten")
            } footer: {
                Text("Nur auf Wunsch. Beispieldaten werden getrennt von deinen eigenen Daten verwaltet.")
            }
            if !store.unreadableRecords.isEmpty {
                Section {
                    Text("\(store.unreadableRecords.count) Datensätze stammen aus einer neueren App-Version oder konnten nicht gelesen werden. Sie bleiben unverändert erhalten und sind in Backups enthalten.")
                        .font(.footnote)
                }
            }
            Section {
                Button("Alle Daten löschen …", role: .destructive) { confirmDeleteAll = true }
            } footer: {
                Text("Vor dem Löschen wird ein lokales Backup erstellt.")
            }
        }
        .pothosBackground()
        .navigationTitle("Daten")
        .sheet(item: $shareFile) { f in ActivityView(items: [f.url]) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): run { inspection = try BackupService.inspect(url: url) }
            case .failure(let error): message = error.localizedDescription
            }
        }
        .sheet(isPresented: Binding(get: { inspection != nil }, set: { if !$0 { inspection = nil } })) {
            if let inspection { ImportPreview(inspection: inspection) { mode in
                run {
                    let r = try BackupService.restore(inspection, mode: mode, store: store)
                    message = String(localized: "Import abgeschlossen: \(r.inserted) neu, \(r.updated) aktualisiert, \(r.skipped) übersprungen, \(r.failed) fehlerhaft.")
                }
                self.inspection = nil
            } }
        }
        .alert("Hinweis", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(message ?? "") }
        .alert("Alle Daten löschen?", isPresented: $confirmDeleteAll) {
            TextField("LÖSCHEN eingeben", text: $deleteConfirmText)
            Button("Abbrechen", role: .cancel) { deleteConfirmText = "" }
            Button("Endgültig löschen", role: .destructive) {
                guard deleteConfirmText.trimmed.uppercased() == "LÖSCHEN" || deleteConfirmText.trimmed.uppercased() == "DELETE" else {
                    message = String(localized: "Bestätigung falsch – nichts wurde gelöscht.")
                    return
                }
                run {
                    try BackupService.writeLocalBackup(store: store, reason: "before-delete", keep: 12)
                    try store.deleteAllData()
                    MediaStore.deleteAll()
                    Seeder.seedBaseConfiguration(store)
                }
                deleteConfirmText = ""
            }
        } message: {
            Text("Gib LÖSCHEN ein, um alle Daten zu entfernen. Eine Sicherung wird vorher lokal abgelegt.")
        }
    }

    private func run(_ action: () throws -> Void) {
        do { try action() } catch { message = error.localizedDescription }
    }
}

struct ImportPreview: View {
    let inspection: BackupService.Inspection
    let onImport: (ImportMode) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var mode: ImportMode = .merge

    var body: some View {
        let report = inspection.report
        NavigationStack {
            Form {
                Section("Backup") {
                    LabeledContent("Erstellt", value: Formatters.dateTime(report.createdAt))
                    LabeledContent("App-Version", value: report.appVersion)
                    LabeledContent("Schema", value: "\(report.schemaVersion)")
                    LabeledContent("Gültige Datensätze", value: "\(report.totalValid)")
                    LabeledContent("Medien", value: "\(report.mediaCount)")
                    if !report.invalid.isEmpty { LabeledContent("Fehlerhaft", value: "\(report.invalid.count)").foregroundStyle(Theme.caution) }
                    if !report.unknownKinds.isEmpty { LabeledContent("Unbekannte Typen", value: "\(report.unknownKinds.values.reduce(0, +))") }
                }
                Section {
                    Picker("Modus", selection: $mode) {
                        Text("Zusammenführen").tag(ImportMode.merge)
                        Text("Ersetzen").tag(ImportMode.replace)
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(mode == .merge
                         ? "Neue Datensätze werden ergänzt. Bei gleichen IDs gewinnt die jeweils neuere Version."
                         : "Alle lokalen Daten werden durch das Backup ersetzt. Eine Sicherung des aktuellen Stands wird vorher automatisch erstellt.")
                }
                Section {
                    Button(mode == .merge ? "Zusammenführen" : "Ersetzen", role: mode == .replace ? .destructive : nil) {
                        onImport(mode)
                        dismiss()
                    }
                    .disabled(!report.isUsable)
                }
            }
            .pothosBackground()
            .navigationTitle("Import prüfen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } } }
        }
    }
}

struct LocalBackupsView: View {
    @Environment(PothosStore.self) private var store
    @State private var shareFile: ShareFile?
    @State private var inspection: BackupService.Inspection?
    @State private var message: String?
    @State private var backups: [URL] = []

    var body: some View {
        List {
            Section {
                Button("Jetzt lokales Backup erstellen") {
                    do { try BackupService.writeLocalBackup(store: store, reason: "manual"); backups = BackupService.localBackups() } catch { message = error.localizedDescription }
                }
            } footer: {
                Text("Lokale Backups liegen im App-Container und sind Teil der iPhone-Sicherung (iCloud/Finder). Bei Verlust des Geräts helfen nur exportierte Backups.")
            }
            ForEach(backups, id: \.self) { url in
                HStack {
                    Text(url.lastPathComponent).font(.caption.monospaced())
                    Spacer()
                    Menu {
                        Button("Teilen / Exportieren") { shareFile = ShareFile(url: url) }
                        Button("Wiederherstellen …") {
                            do { inspection = try BackupService.inspect(url: url) } catch { message = error.localizedDescription }
                        }
                        Button("Löschen", role: .destructive) { try? FileManager.default.removeItem(at: url); backups = BackupService.localBackups() }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
        }
        .pothosBackground()
        .navigationTitle("Lokale Backups")
        .onAppear { backups = BackupService.localBackups() }
        .sheet(item: $shareFile) { f in ActivityView(items: [f.url]) }
        .sheet(isPresented: Binding(get: { inspection != nil }, set: { if !$0 { inspection = nil } })) {
            if let inspection { ImportPreview(inspection: inspection) { mode in
                do {
                    let r = try BackupService.restore(inspection, mode: mode, store: store)
                    message = String(localized: "Wiederhergestellt: \(r.inserted) neu, \(r.updated) aktualisiert.")
                } catch { message = error.localizedDescription }
                self.inspection = nil
                backups = BackupService.localBackups()
            } }
        }
        .alert("Hinweis", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(message ?? "") }
    }
}
