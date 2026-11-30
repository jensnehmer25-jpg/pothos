import SwiftUI
import PothosKit

/// "Define Your Destiny" – guided, skippable, resumable onboarding.
/// Progress is stored after every step; everything is editable later.
struct OnboardingView: View {
    @Environment(PothosStore.self) private var store
    @Environment(NotificationService.self) private var notifications
    @State private var step = 0
    @State private var profile = UserProfile()
    @State private var identity: [String: String] = [:]
    @State private var manifesto = ""
    @State private var habitKeys: Set<String> = Set(SeedCatalog.habits.map(\.key))
    @State private var addBooks = true
    @State private var startProgramme = false
    @State private var loaded = false

    private let steps = 7

    var body: some View {
        VStack(spacing: 0) {
            if step > 0 {
                ProgressView(value: Double(step), total: Double(steps - 1))
                    .tint(Theme.accent)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
            }
            Group {
                switch step {
                case 0: welcome
                case 1: profileStep
                case 2: identityStep
                case 3: valuesStep
                case 4: manifestoStep
                case 5: configurationStep
                default: notificationStep
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if step > 0 {
                HStack {
                    Button("Zurück") { go(to: step - 1) }
                    Spacer()
                    Button("Später fortsetzen") { saveCurrentStep(); finish(skipped: true) }
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Button(step == steps - 1 ? "Beginnen" : "Weiter") {
                        if step == steps - 1 { finish(skipped: false) } else { go(to: step + 1) }
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("onboardingNext")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Theme.backgroundSecondary)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear(perform: load)
    }

    // MARK: Steps

    private var welcome: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Spacer(minLength: 40)
                Text("Π")
                    .font(.system(size: 72, weight: .regular, design: .serif))
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity)
                VStack(spacing: 6) {
                    Text("PÓTHOS").font(.pothosDisplay).tracking(8)
                    Text("The Art of Becoming").font(.pothosQuote).foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                Text("πόθος – die Sehnsucht nach dem noch Unerreichten. Dein Charakter wird nicht nur durch Gedanken geformt, sondern durch Entscheidungen, Gewohnheiten und Handlungen.")
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Pillar.allCases) { p in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: p.symbol).foregroundStyle(p.color).frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(p.label) – \(p.theme.text)").font(.subheadline.weight(.semibold))
                                Text(p.creed.text).font(.pothosQuote).foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                }
                .padding(16)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
                Button {
                    go(to: 1)
                } label: {
                    Text("Define Your Destiny").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("startOnboarding")
                Button("Überspringen – später einrichten") { finish(skipped: true) }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityIdentifier("skipOnboarding")
            }
            .padding(24)
        }
    }

    private var profileStep: some View {
        Form {
            Section {
                StepHeader(title: String(localized: "Über dich"), text: String(localized: "Diese Angaben sind eine editierbare Ausgangskonfiguration."))
            }
            Section("Person") {
                TextField("Vorname und Name", text: $profile.name).accessibilityIdentifier("onboardingName")
                OptionalDayField(title: String(localized: "Geburtsdatum (für Alter je Zeithorizont)"), day: $profile.birthDate, defaultDay: LocalDay(year: 1994, month: 1, day: 1))
            }
            Section("Beruf") {
                TextField("Aktuelle Position", text: $profile.currentPosition)
                TextField("Organisation", text: $profile.organization)
                TextField("Berufliche Ausrichtung", text: $profile.careerAspiration)
            }
            Section("Persönliches Leitmotiv") {
                LongTextField(title: String(localized: "Leitmotiv"), text: $profile.motto)
            }
        }
        .pothosBackground()
    }

    private var identityStep: some View {
        Form {
            Section {
                StepHeader(title: String(localized: "Meine Identität"), text: String(localized: "Nimm dir Zeit. Beantworte, was sich heute klar anfühlt – den Rest kannst du jederzeit ergänzen. Jede gespeicherte Fassung bleibt im Verlauf erhalten."))
            }
            QuestionFields(questions: QuestionCatalog.identity, answers: $identity)
        }
        .pothosBackground()
    }

    private var valuesStep: some View {
        VStack(spacing: 0) {
            StepHeader(title: String(localized: "Meine Werte"), text: String(localized: "Wähle fünf bis zehn Werte und beschreibe, was jeder für dich bedeutet. Ziehe zum Priorisieren (Bearbeiten)."))
                .padding()
            NavigationStack { ValuesView() }
        }
    }

    private var manifestoStep: some View {
        Form {
            Section {
                StepHeader(title: String(localized: "Mein Manifest"), text: String(localized: "Dein persönliches Bekenntnis. Übernimm den Entwurf, passe ihn an oder schreibe dein eigenes."))
            }
            Section {
                TextEditor(text: $manifesto).font(.pothosQuote).frame(minHeight: 300)
                if manifesto.isBlank {
                    Button("Startentwurf übernehmen") { manifesto = SeedCatalog.manifestoDraft.text }
                } else {
                    Button("Leeren", role: .destructive) { manifesto = "" }
                }
            }
        }
        .pothosBackground()
    }

    private var configurationStep: some View {
        Form {
            Section {
                StepHeader(title: String(localized: "Startkonfiguration"), text: String(localized: "Alle Vorlagen sind optional, anpassbar und jederzeit deaktivierbar."))
            }
            Section("Startgewohnheiten") {
                ForEach(SeedCatalog.habits, id: \.key) { seed in
                    Toggle(isOn: Binding(get: { habitKeys.contains(seed.key) }, set: { on in if on { habitKeys.insert(seed.key) } else { habitKeys.remove(seed.key) } })) {
                        VStack(alignment: .leading) {
                            Text(seed.name.text)
                            Text("\(seed.pillar.label) · \(seed.schedule.summary)").font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
            }
            Section {
                Toggle("Kuratierte Startbibliothek (23 Bücher)", isOn: $addBooks)
                Toggle("90-Tage-Programm heute starten", isOn: $startProgramme)
            } footer: {
                Text("Die Bücher werden ohne ISBN, Ausgabe oder Seitenzahl angelegt – ergänze sie aus deiner Ausgabe oder per Buchsuche.")
            }
        }
        .pothosBackground()
    }

    private var notificationStep: some View {
        Form {
            Section {
                StepHeader(title: String(localized: "Erinnerungen"), text: String(localized: "PÓTHOS erinnert dich morgens an deine Tagesmission und abends an deine Reflexion – lokal auf dem Gerät, ohne Server. Du kannst jede Erinnerung einzeln anpassen oder abschalten."))
            }
            Section("Uhrzeiten") {
                TimeField(title: String(localized: "Morgenritual"),
                          hour: notificationBinding(.morning, \.hour), minute: notificationBinding(.morning, \.minute))
                TimeField(title: String(localized: "Abendreflexion"),
                          hour: notificationBinding(.evening, \.hour), minute: notificationBinding(.evening, \.minute))
            }
            Section {
                switch notifications.status {
                case .authorized, .provisional, .ephemeral:
                    Label("Benachrichtigungen erlaubt", systemImage: "checkmark.circle").foregroundStyle(Theme.positive)
                case .denied:
                    Text("Benachrichtigungen sind in iOS deaktiviert. Die App funktioniert trotzdem vollständig.").font(.footnote)
                default:
                    Button("Benachrichtigungen erlauben") {
                        Task {
                            await notifications.requestAuthorization()
                            store.updateSettings { $0.notificationsExplained = true }
                        }
                    }
                    .accessibilityIdentifier("allowNotifications")
                }
            } footer: {
                Text("Ohne Erlaubnis funktioniert die App weiterhin vollständig.")
            }
        }
        .pothosBackground()
        .task { await notifications.refreshStatus() }
    }

    private func notificationBinding(_ kind: NotificationKind, _ key: WritableKeyPath<NotificationSetting, Int>) -> Binding<Int> {
        Binding(get: { store.settings.notification(kind)[keyPath: key] },
                set: { v in
                    var s = store.settings.notification(kind)
                    s[keyPath: key] = v
                    store.updateSettings { $0.setNotification(kind, s) }
                })
    }

    // MARK: Flow

    private func load() {
        guard !loaded else { return }
        loaded = true
        profile = store.profile
        identity = store.currentIdentity?.answers ?? [:]
        manifesto = store.manifesto?.text ?? ""
        step = min(max(0, profile.onboardingStep), steps - 1)
    }

    private func go(to newStep: Int) {
        saveCurrentStep()
        withAnimation(.easeInOut(duration: 0.2)) { step = max(0, min(steps - 1, newStep)) }
        store.updateProfile { $0.onboardingStep = step }
        profile.onboardingStep = step
    }

    private func saveCurrentStep() {
        switch step {
        case 1:
            let p = profile
            store.updateProfile { stored in
                stored.name = p.name.trimmed
                stored.birthDate = p.birthDate
                stored.currentPosition = p.currentPosition
                stored.organization = p.organization
                stored.careerAspiration = p.careerAspiration
                stored.motto = p.motto
            }
        case 2:
            if !identity.values.allSatisfy(\.isBlank) { store.saveIdentity(answers: identity, note: String(localized: "Onboarding")) }
        case 4:
            if !manifesto.isBlank && manifesto != store.manifesto?.text { store.saveManifesto(text: manifesto, showOnDashboard: true) }
        default:
            break
        }
    }

    private func finish(skipped: Bool) {
        if !skipped {
            let lang = store.settings.language
            Seeder.seedHabits(store, keys: habitKeys, language: lang)
            if addBooks { Seeder.seedBooks(store, language: lang) }
            if startProgramme && store.activeProgramme == nil { store.startProgramme() }
        }
        store.updateProfile { p in
            p.onboardingCompleted = true
            if !skipped { p.onboardingStep = 0 }
        }
        store.flush()
    }
}

struct StepHeader: View {
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.pothosTitle).foregroundStyle(Theme.textPrimary)
            Text(text).font(.subheadline).foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
