import SwiftUI
import PothosKit

struct RootView: View {
    @Environment(PothosStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(AppLockManager.self) private var lock
    @Environment(NotificationService.self) private var notifications
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var router = router
        let settings = store.settings
        ZStack {
            if store.profile.onboardingCompleted {
                MainTabView()
            } else {
                OnboardingView()
            }
            if lock.isLocked {
                LockScreen()
                    .transition(.opacity)
                    .zIndex(2)
            } else if settings.privacyShieldEnabled && scenePhase != .active {
                PrivacyShield()
                    .zIndex(3)
            }
        }
        .overlay(alignment: .bottom) { ToastOverlay() }
        .preferredColorScheme(colorScheme(settings.appearance))
        .sheet(item: $router.sheet) { sheet in
            SheetHost(sheet: sheet)
                .environment(store)
                .environment(router)
                .environment(lock)
                .environment(notifications)
        }
    }

    private func colorScheme(_ appearance: Appearance) -> ColorScheme? {
        switch appearance {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

struct MainTabView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            TodayView()
                .tabItem { Label("Heute", systemImage: "sun.horizon") }
                .tag(AppRouter.Tab.today)
            StrategyView()
                .tabItem { Label("Strategie", systemImage: "map") }
                .tag(AppRouter.Tab.strategy)
            DevelopmentView()
                .tabItem { Label("Entwicklung", systemImage: "figure.mind.and.body") }
                .tag(AppRouter.Tab.development)
            LibraryView()
                .tabItem { Label("Bibliothek", systemImage: "books.vertical") }
                .tag(AppRouter.Tab.library)
            ChronicleView()
                .tabItem { Label("Chronik", systemImage: "clock.arrow.circlepath") }
                .tag(AppRouter.Tab.chronicle)
        }
    }
}

/// Presents sheets requested by deep links / notifications.
struct SheetHost: View {
    let sheet: AppRouter.Sheet
    @Environment(PothosStore.self) private var store

    var body: some View {
        switch sheet {
        case .morning:
            MorningCheckInView(day: store.today)
        case .evening:
            EveningCheckInView(day: store.today)
        case .settings:
            SettingsView()
        case .knowledgeReview:
            NavigationStack { KnowledgeReviewView() }
        case .review(let kind):
            NavigationStack { ReviewEditorView(kind: kind, period: ReviewEngine.suggestedPeriod(kind, store: store)) }
        case .goal(let id):
            NavigationStack { GoalDetailView(goalID: id).closeButton() }
        case .decision(let id):
            NavigationStack { DecisionEditorView(decisionID: id).closeButton() }
        case .book(let id):
            NavigationStack { BookDetailView(bookID: id).closeButton() }
        }
    }
}

struct LockScreen: View {
    @Environment(AppLockManager.self) private var lock

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Text("Π")
                .font(.system(size: 64, weight: .regular, design: .serif))
                .foregroundStyle(Theme.accent)
            Text("PÓTHOS")
                .font(.pothosTitle)
                .tracking(6)
                .foregroundStyle(Theme.textPrimary)
            Text("The Art of Becoming")
                .font(.pothosQuote)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            Button {
                Task { await lock.unlock() }
            } label: {
                Label("Mit \(lock.biometryLabel) entsperren", systemImage: "lock.open")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("unlockButton")
            if let error = lock.lastError {
                Text(error).font(.caption).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .task { await lock.unlock() }
    }
}

/// Covers the content in the app switcher.
struct PrivacyShield: View {
    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            Text("Π")
                .font(.system(size: 56, design: .serif))
                .foregroundStyle(Theme.accent)
        }
    }
}

/// Undo toast for deletions and save-error banner.
struct ToastOverlay: View {
    @Environment(PothosStore.self) private var store

    var body: some View {
        VStack(spacing: 8) {
            if let error = store.lastSaveError {
                InfoBanner(text: String(localized: "Änderungen konnten noch nicht gespeichert werden. Neuer Versuch folgt automatisch. (\(error))"),
                           symbol: "exclamationmark.triangle", tint: Theme.caution)
            }
            if let deletion = store.recentDeletion {
                HStack {
                    Image(systemName: "trash")
                    Text(deletion.label.isEmpty ? String(localized: "Gelöscht") : String(localized: "„\(deletion.label)“ gelöscht"))
                        .lineLimit(1)
                    Spacer()
                    Button("Rückgängig") { withAnimation { store.undoLastDeletion() } }
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .padding(14)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .task(id: deletion.id) {
                    try? await Task.sleep(nanoseconds: 6_000_000_000)
                    if store.recentDeletion?.id == deletion.id { withAnimation { store.clearRecentDeletion() } }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 60)
        .animation(.default, value: store.recentDeletion?.id)
    }
}

extension View {
    /// Adds a "Schließen" button for views presented in sheets.
    func closeButton() -> some View { modifier(CloseButtonModifier()) }
}

struct CloseButtonModifier: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Schließen") { dismiss() }
            }
        }
    }
}
