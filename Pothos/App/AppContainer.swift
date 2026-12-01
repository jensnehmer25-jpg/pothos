import Foundation
import SwiftUI
import Observation
import PothosKit

/// Navigation state shared by deep links, notifications and the mentor.
@MainActor
@Observable
final class AppRouter {
    enum Tab: Hashable {
        case today, strategy, development, library, chronicle
    }

    enum Sheet: Identifiable, Hashable {
        case morning, evening, settings, knowledgeReview
        case review(ReviewKind)
        case goal(UUID)
        case decision(UUID)
        case book(UUID)

        var id: String {
            switch self {
            case .morning: return "morning"
            case .evening: return "evening"
            case .settings: return "settings"
            case .knowledgeReview: return "knowledgeReview"
            case .review(let k): return "review.\(k.rawValue)"
            case .goal(let id): return "goal.\(id)"
            case .decision(let id): return "decision.\(id)"
            case .book(let id): return "book.\(id)"
            }
        }
    }

    var tab: Tab = .today
    var sheet: Sheet?

    func open(_ urlString: String) {
        guard let link = DeepLink(url: urlString) else { return }
        open(link)
    }

    func open(_ link: DeepLink) {
        switch link {
        case .today: tab = .today
        case .morningCheckIn: tab = .today; sheet = .morning
        case .eveningCheckIn: tab = .today; sheet = .evening
        case .library: tab = .library
        case .book(let id): tab = .library; sheet = .book(id)
        case .review(let kind): tab = .chronicle; sheet = .review(kind)
        case .goal(let id): sheet = .goal(id)
        case .decision(let id): sheet = .decision(id)
        case .knowledgeReview: tab = .library; sheet = .knowledgeReview
        case .habits: tab = .development
        case .strategy: tab = .strategy
        case .journal: tab = .chronicle
        }
    }
}

/// Owns the store and all services. Created once at launch.
@MainActor
final class AppContainer {
    let store: PothosStore
    let router = AppRouter()
    let notifications = NotificationService()
    let lock = AppLockManager()
    let isUITesting: Bool

    init(store: PothosStore, isUITesting: Bool) {
        self.store = store
        self.isUITesting = isUITesting
    }

    static func bootstrap() throws -> AppContainer {
        let args = ProcessInfo.processInfo.arguments
        let uiTesting = args.contains("-uitesting")
        let backend: PersistenceBackend
        if uiTesting {
            backend = InMemoryBackend()
        } else {
            backend = SwiftDataBackend(container: try SwiftDataBackend.makeContainer())
        }
        let store = try PothosStore(backend: backend)
        let preferred = Locale.preferredLanguages.first ?? "de"
        Seeder.seedBaseConfiguration(store, language: preferred.hasPrefix("en") ? .en : .de)
        if uiTesting && args.contains("-skipOnboarding") {
            store.updateProfile { $0.onboardingCompleted = true; $0.name = "Test" }
        }
        if uiTesting && args.contains("-sampleData") {
            // Screenshot tour: starter templates + clearly marked sample data.
            Seeder.seedHabits(store)
            store.save(store.habits.items.map { h in var x = h; x.startDay = store.today.adding(days: -30); return x })
            Seeder.seedBooks(store)
            Seeder.adoptManifestoDraft(store)
            Seeder.importSampleData(store)
            store.startProgramme(on: store.today.adding(days: -11))
            store.updateProfile { $0.name = "Demo" }
        }
        AppLanguage.current = store.settings.language
        let container = AppContainer(store: store, isUITesting: uiTesting)
        container.wire()
        return container
    }

    private func wire() {
        lock.applyLaunchPolicy(settings: store.settings)
        let router = self.router
        NotificationDelegate.shared.onOpen = { link in
            MainActor.assumeIsolated { router.open(link) }
        }
        if let pending = NotificationDelegate.shared.pendingLink {
            router.open(pending)
            NotificationDelegate.shared.pendingLink = nil
        }
        store.onChange = { [weak self] in
            guard let self else { return }
            AppLanguage.current = self.store.settings.language
            self.notifications.scheduleReschedule(store: self.store)
        }
    }

    /// Called when the app becomes active.
    func didBecomeActive() {
        Task {
            await notifications.reschedule(store: store)
        }
        WidgetBridge.publish(store: store)
    }

    /// Called when the app moves to the background: save, back up, publish.
    func didEnterBackground() {
        store.flush()
        lock.didEnterBackground()
        if !isUITesting { BackupService.autoBackupIfNeeded(store: store) }
        WidgetBridge.publish(store: store)
        TempFiles.cleanUp()
    }
}

/// Launch state: either a ready container or a startup error (never a crash).
@MainActor
@Observable
final class AppBoot {
    private(set) var container: AppContainer?
    private(set) var error: String?

    init() { start() }

    func start() {
        do {
            container = try AppContainer.bootstrap()
            error = nil
        } catch {
            self.error = String(describing: error)
        }
    }
}
